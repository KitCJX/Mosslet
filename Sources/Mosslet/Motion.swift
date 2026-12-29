import AppKit
import PetLife

enum GestureClip: Equatable {
    case idle, blink
    case walk(Int)
    case eat(String)
    case play, clean
    case grow(Int)
    case party(Occasion, preview: Bool)
    case tend(String)
    case game(String, won: Bool)

    var length: Int {
        switch self {
        case .idle: 0
        case .blink: 1
        case .walk: 16
        case .grow, .party: 18
        case .game("train", _): 24
        default: 12
        }
    }

    // Local UI actions and changes received from the CLI or socket take the same path.
    static func activity(from old: World, to new: World) -> Self {
        let land = new.estate
        let key =
            land.total.keys.first {
                $0 != "wins" && !$0.hasSuffix("Wins") && land.total[$0] != old.estate.total[$0]
            } ?? ""
        if land.section == "games", !key.isEmpty {
            return .game(key, won: land.total["wins"] != old.estate.total["wins"])
        }
        if key.hasPrefix("eat-") { return .eat(String(key.dropFirst(4))) }
        if let food = Food.allCases.first(where: {
            old.pet.life.snacks[$0.rawValue] != new.pet.life.snacks[$0.rawValue]
        }) {
            return .eat(food.rawValue)
        }
        if key == "harvest" { return .tend(old.estate.plot?.kind ?? "fruit") }
        return .tend(key)
    }
}

struct MotionFrame: Equatable {
    var beat = 0
    var clip: GestureClip = .idle
    var index = 0

    // A preview borrows the clock but never changes the live house's outfit.
    func displayed(preview: Occasion? = nil) -> Self {
        if case .party(let day, let sample) = clip {
            return (sample ? preview == day : preview == nil) ? self : Self(beat: beat)
        }
        return preview == nil ? self : Self(beat: beat)
    }
    var celebration: Occasion? {
        if case .party(let day, _) = clip { return day }
        return nil
    }

    var wave: Int { [0, 1, 2, 1, 0, -1, -2, -1][beat % 8] }
    var jump: Int { [0, 4, 7, 8, 7, 4][index % 6] }
    var previousKind: Int? {
        if case .grow(let kind) = clip, index < 8 { return kind }
        return nil
    }
    var game: String? {
        guard case .game(let key, _) = clip else { return nil }
        if key == "fish" || key == "reel" || key == "slack" { return "fish" }
        if key.hasPrefix("dig") { return "dig" }
        if key == "train" || key == "hide" || key.hasPrefix("note") { return "train" }
        if ["jam", "stir", "stoke", "cool"].contains(key) { return "jam" }
        return nil
    }
    func echoNote(_ pattern: [Int]) -> Int? {
        guard clip == .game("train", won: false), index % 4 != 3, pattern.indices.contains(index / 4) else {
            return nil
        }
        return pattern[index / 4]
    }
    var won: Bool {
        if case .game(_, let win) = clip { return win }
        return false
    }

    mutating func advance(sleeping: Bool, egg: Bool) {
        if clip == .idle {
            beat += 1
            guard !sleeping, !egg else { return }
            switch beat % 20 {
            case 4, 12: clip = .blink
            case 18: clip = .walk(beat % 40 == 18 ? 1 : -1)
            default: break
            }
        } else {
            index += 1
            if index % 3 == 0 { beat += 1 }
            if index >= clip.length {
                clip = .idle
                index = 0
            }
        }
    }
}

// Only the drawing views subscribe. An animation never publishes a world update.
@MainActor
final class SceneMotion: ObservableObject {
    @Published var frame = MotionFrame()
    private var timer: Timer?
    private var sleeping = false
    private var egg = false
    private(set) var enabled = false

    deinit { timer?.invalidate() }

    func update(visible: Bool, reduced: Bool, night: Bool, egg: Bool) {
        let running = visible && !reduced
        guard enabled != running || sleeping != night || self.egg != egg else { return }
        enabled = running
        sleeping = night
        self.egg = egg
        timer?.invalidate()
        frame = MotionFrame()
        if running { schedule() }
    }

    func play(_ clip: GestureClip) {
        guard enabled else { return }
        timer?.invalidate()
        frame = MotionFrame(beat: frame.beat, clip: clip)
        schedule()
    }

    private func schedule() {
        let low = ProcessInfo.processInfo.isLowPowerModeEnabled
        let delay = frame.clip == .idle ? (sleeping || low ? 2.5 : 1.3) : (low ? 0.2 : 0.125)
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.enabled else { return }
                EnergyAudit.shared.motionFires += 1
                self.frame.advance(sleeping: self.sleeping, egg: self.egg)
                self.schedule()
            }
        }
        timer.tolerance = delay * 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}
