import AppKit
import PetLife
import SwiftUI

// Optional counters for the Release idle check. Only visibility changes write to the audit file.
final class EnergyAudit {
    static let shared = EnergyAudit()
    let path = ProcessInfo.processInfo.environment["MOSSLET_AUDIT"]
    var draws = 0, clockFires = 0, motionFires = 0
    func visibility(home: Bool, book: Bool) {
        guard let path else { return }
        let line =
            "\(Date().timeIntervalSince1970) home=\(home) book=\(book) draws=\(draws) clock=\(clockFires) motion=\(motionFires)\n"
        if !FileManager.default.fileExists(atPath: path) { FileManager.default.createFile(atPath: path, contents: nil) }
        if let file = FileHandle(forWritingAtPath: path) {
            defer { try? file.close() }
            _ = try? file.seekToEnd()
            try? file.write(contentsOf: Data(line.utf8))
        }
    }
}
@MainActor
final class Garden: ObservableObject {
    @Published private(set) var world: World
    @Published private(set) var now = Date()
    let motion = SceneMotion()
    @Published var problem: String?
    @Published var exploreTab = "today"
    @Published var page: Page = .habitat
    @Published private(set) var response = ""
    private let service: GameService
    private var changes: DispatchSourceFileSystemObject?
    @Published private(set) var homeVisible = false
    @Published private(set) var bookVisible = false
    private var clockTimer: Timer?
    private var noticeUntil = Date.distantPast
    var pet: Pet { world.pet.observed(at: now) }
    var festivals: FestivalDay { world.festivals(at: now) }
    var night: Bool { World.sleeping(at: now) }

    init(service: GameService = GameService()) throws {
        self.service = service
        world = try service.read()
        // Atomic saves replace the inode, so observe the directory rather than the JSON file.
        let fd = open(service.directory.path, O_EVTONLY | O_CLOEXEC)
        guard fd >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
        source.setEventHandler { [weak self] in
            guard let self, homeVisible || bookVisible else { return }
            reload(showActivity: true)
        }
        source.setCancelHandler { close(fd) }
        changes = source
        source.resume()
    }

    deinit { changes?.cancel() }

    private func reload(showActivity: Bool = false) {
        do {
            let latest = try service.read()
            guard latest != world else { return }
            display(latest, showActivity: showActivity)
        } catch {
            problem = error.localizedDescription
        }
    }
    func visibility(home: Bool, book: Bool) {
        guard home != homeVisible || book != bookVisible else { return }
        homeVisible = home
        bookVisible = book
        clockTimer?.invalidate()

        EnergyAudit.shared.visibility(home: home, book: book)
        guard home || book else {
            motionPreferenceChanged()
            return
        }
        reload()
        refresh()
        scheduleClock()
    }
    private func refresh() {
        now = Date()
        if now >= noticeUntil { response = "" }
        motionPreferenceChanged()
        guard homeVisible || bookVisible else { return }
        let kind = Art.kind(pet, at: now)
        let key = "lastSeenForm"
        let prefix = pet.id.uuidString + "/"
        let previous = UserDefaults.standard.string(forKey: key) ?? ""
        guard previous != prefix + String(kind) else { return }
        UserDefaults.standard.set(prefix + String(kind), forKey: key)
        if previous.hasPrefix(prefix), let old = Int(previous.dropFirst(prefix.count)), (0..<min(3, kind)).contains(old)
        {
            motion.play(.grow(old))
        }
    }
    private func scheduleClock() {
        clockTimer?.invalidate()
        guard homeVisible || bookVisible else { return }
        let date = Date()
        var next = date.addingTimeInterval(60 - date.timeIntervalSince1970.truncatingRemainder(dividingBy: 60))
        for age in [Pet.hatchAge, Pet.youngAge, Pet.adultAge] {
            let change = world.pet.born.addingTimeInterval(age)
            if change > date { next = min(next, change) }
        }
        let estate = world.estate
        for change in [estate.plot?.ready, estate.trip?.ready, estate.nest?.ready, estate.guestUntil].compactMap({ $0 })
        {
            if change > date { next = min(next, change) }
        }
        if noticeUntil > date { next = min(next, noticeUntil) }
        clockTimer = after(max(0.05, next.timeIntervalSinceNow)) { [weak self] in
            guard let self else { return }
            EnergyAudit.shared.clockFires += 1
            refresh()
            scheduleClock()
        }
    }
    private func after(_ delay: TimeInterval, _ block: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: delay, repeats: false) { _ in MainActor.assumeIsolated { block() } }
        timer.tolerance = min(1, delay * 0.08)
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }
    private func display(_ latest: World, showActivity: Bool, food: Food? = nil) {
        let before = world.pet
        let after = latest.pet
        let previous = world
        let activity = latest.estate.total != previous.estate.total
        world = latest
        refresh()
        guard showActivity else {
            response = ""
            return
        }
        let clip: GestureClip
        if after.id != before.id {
            response = gameText("A new egg has arrived!", "ไข่รุ่นใหม่มาถึงแล้ว")
            clip = .tend("egg")
            page = .habitat
        } else if let surprise = festivals.found.first(where: {
            previous.estate.dates[$0.stamp] != latest.estate.dates[$0.stamp]
        }) {
            response = "✦ " + surprise.costume
            clip = .party(surprise, preview: false)
        } else if activity {
            response = latest.estate.log.first ?? ""
            clip = .activity(from: previous, to: latest)
        } else if after.habitat != before.habitat {
            response = gameText("New home · \(after.habitat.title)", "ย้ายไป\(after.habitat.title)แล้ว")
            clip = .tend("move")
        } else if after.fed != before.fed || food != nil {
            response =
                food.map { gameText("All full · \($0.title)", "อิ่มแล้ว · \($0.title)") } ?? gameText("All full!", "อิ่มแล้ว")
            clip = food.map { .eat($0.rawValue) } ?? .activity(from: previous, to: latest)
        } else if after.playCount != before.playCount {
            response = gameText("That was fun!", "เล่นด้วยกันแล้ว")
            clip = .play
        } else if after.cleanCount != before.cleanCount {
            response = gameText("All clean!", "บ้านสะอาดแล้ว")
            clip = .clean
        } else {
            return
        }
        noticeUntil = now.addingTimeInterval(4)
        scheduleClock()
        motion.play(clip)
    }
    private func commit(_ action: GameAction) {
        do {
            let latest = try service.perform(action, for: world.pet.id)
            if case .care(.feed(let food)) = action {
                display(latest, showActivity: true, food: food)
            } else {
                display(latest, showActivity: true)
            }
        } catch {
            reload()
            problem = error.localizedDescription
        }
    }
    func explore(_ id: String) { commit(.explore(id)) }
    func care(_ action: Care) { commit(.care(action)) }
    func hatch(_ mate: Mate) { commit(.breed(mate.id)) }
    func clearFeedback() { response = "" }
    func motionPreferenceChanged() {
        motion.update(
            visible: homeVisible || bookVisible, reduced: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
            night: night, egg: world.pet.stage(at: now) == .egg)
    }
}
