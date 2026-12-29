import Darwin
import Foundation

public enum SaveIssue: LocalizedError {
    case alreadyOpen, unsupported, damaged
    public var errorDescription: String? {
        switch self {
        case .alreadyOpen:
            gameText(
                "The save is busy. Try again or quit the older version of Mosslet.",
                "เซฟกำลังถูกใช้งาน ลองอีกครั้งหรือปิด Mosslet รุ่นเดิม")
        case .unsupported: gameText("This save belongs to a different version of Mosslet.", "เซฟนี้มาจากเกมเวอร์ชันอื่น")
        case .damaged:
            gameText(
                "Mosslet could not read your save. The original file is still available.",
                "อ่านไฟล์เซฟไม่ได้ เกมเก็บไฟล์เดิมไว้ให้ตรวจสอบ")
        }
    }
}
public final class SaveFile {
    public let url: URL
    private let handle: Int32
    public init(directory: URL, lockTimeout: TimeInterval = 0) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("garden.json")
        let fd = open(directory.appendingPathComponent("garden.lock").path, O_RDWR | O_CREAT | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
        let deadline = ProcessInfo.processInfo.systemUptime + lockTimeout
        while flock(fd, LOCK_EX | LOCK_NB) != 0 {
            let code = errno
            if code == EINTR { continue }
            guard code == EWOULDBLOCK else {
                close(fd)
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(code))
            }
            guard ProcessInfo.processInfo.systemUptime < deadline else {
                close(fd)
                throw SaveIssue.alreadyOpen
            }
            usleep(5_000)
        }
        handle = fd
    }
    deinit { close(handle) }
    public func loadOrCreate(at now: Date = Date()) throws -> World {
        let data: Data
        do { data = try Data(contentsOf: url) } catch let error as NSError
            where error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoSuchFileError
        {
            let world = World(at: now)
            try write(world)
            return world
        }
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw SaveIssue.damaged }
        guard [1, 2].contains(header.version) else { throw SaveIssue.unsupported }
        guard let world = try? JSONDecoder().decode(World.self, from: data) else { throw SaveIssue.damaged }
        guard world.estate.round?.valid != false, (0...1_000_000).contains(world.estate.chapter),
            world.estate.coins >= 0, world.estate.items.values.allSatisfy({ $0 >= 0 })
        else { throw SaveIssue.damaged }
        if header.version == 1 { legacy = data }
        return world
    }
    private struct Header: Decodable { let version: Int }
    public func write(_ world: World) throws {
        if world.version == 2, let original = legacy {
            let backup = url.deletingLastPathComponent().appendingPathComponent("garden-v1.backup.json")
            if !FileManager.default.fileExists(atPath: backup.path) {
                try original.write(to: backup, options: .withoutOverwriting)
            }
            legacy = nil
        }
        try JSONEncoder().encode(world).write(to: url, options: .atomic)
    }
    private var legacy: Data?
}
