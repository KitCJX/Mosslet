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
    @Published private(set) var pose = 0
    @Published private(set) var step = 0
    @Published var problem: String?
    @Published var page: Page = .habitat
    @Published private(set) var response = ""
    private let service = GameService()
    private var changes: DispatchSourceFileSystemObject?
    @Published private(set) var homeVisible = false
    @Published private(set) var bookVisible = false
    private var clockTimer: Timer?, motionTimer: Timer?
    private var motion: [Int] = []
    private var noticeUntil = Date.distantPast
    var pet: Pet { world.pet.observed(at: now) }
    var night: Bool { World.sleeping(at: now) }
    var phase: Int { night && pose == 0 ? 2 : pose }

    init() throws {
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
        motionTimer?.invalidate()
        motion = []
        step = 0
        pose = 0
        EnergyAudit.shared.visibility(home: home, book: book)
        guard home || book else { return }
        reload()
        refresh()
        scheduleClock()
        scheduleRest()
    }
    private func refresh() {
        now = Date()
        if now >= noticeUntil { response = "" }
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
        if noticeUntil > date { next = min(next, noticeUntil) }
        clockTimer = after(max(0.05, next.timeIntervalSinceNow)) { [weak self] in
            guard let self else { return }
            EnergyAudit.shared.clockFires += 1
            let wasNight = night
            refresh()
            scheduleClock()
            if wasNight != night {
                stopMotion()
                scheduleRest()
            }
        }
    }
    private func after(_ delay: TimeInterval, _ block: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: delay, repeats: false) { _ in MainActor.assumeIsolated { block() } }
        timer.tolerance = min(1, delay * 0.08)
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }
    private func stopMotion() {
        motionTimer?.invalidate()
        motion = []
        pose = 0
        step = 0
    }
    private func scheduleRest() {
        guard homeVisible, !night, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        motionTimer = after(22) { [weak self] in
            guard let self else { return }
            EnergyAudit.shared.motionFires += 1
            motion = [1, 0, 1, 0]
            nextFrame()
        }
    }
    private func nextFrame() {
        guard homeVisible else { return }
        guard !motion.isEmpty else {
            step = 0
            pose = 0
            scheduleRest()
            return
        }
        pose = motion.removeFirst()
        step = motion.count == 2 ? 5 : (motion.count % 2 == 1 ? 3 : 0)
        motionTimer = after(0.32) { [weak self] in
            EnergyAudit.shared.motionFires += 1
            self?.nextFrame()
        }
    }
    private func display(_ latest: World, showActivity: Bool, food: Food? = nil) {
        let before = world.pet
        let after = latest.pet
        world = latest
        refresh()
        guard showActivity else {
            response = ""
            return
        }
        let frame: Int
        if after.id != before.id {
            response = "ไข่รุ่นใหม่มาถึงแล้ว"
            frame = 0
            page = .habitat
        } else if after.habitat != before.habitat {
            response = "ย้ายไป\(after.habitat.title)แล้ว"
            frame = 0
        } else if after.fed != before.fed || food != nil {
            response = food.map { "อิ่มแล้ว · \($0.title)" } ?? "อิ่มแล้ว"
            frame = 3
        } else if after.playCount != before.playCount {
            response = "เล่นด้วยกันแล้ว"
            frame = 4
        } else if after.cleanCount != before.cleanCount {
            response = "บ้านสะอาดแล้ว"
            frame = 5
        } else {
            return
        }
        noticeUntil = now.addingTimeInterval(4)
        scheduleClock()
        stopMotion()
        if frame != 0 && homeVisible && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            motion = [frame, frame, frame]
            nextFrame()
        } else {
            scheduleRest()
        }
    }
    private func commit(_ action: GameAction) {
        do {
            let latest = try service.perform(action, for: world.pet.id)
            if case .care(.feed(let food)) = action {
                display(latest, showActivity: true, food: food)
            } else {
                display(latest, showActivity: true)
            }
        } catch { problem = error.localizedDescription }
    }
    func care(_ action: Care) { commit(.care(action)) }
    func hatch(_ mate: Mate) { commit(.breed(mate.id)) }
    func motionPreferenceChanged() {
        stopMotion()
        scheduleRest()
    }
}
