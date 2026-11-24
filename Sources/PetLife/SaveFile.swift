import Darwin
import Foundation

public enum SaveIssue: LocalizedError {
    case alreadyOpen, unsupported, damaged
    public var errorDescription: String? {
        switch self {
        case .alreadyOpen: "เซฟกำลังถูกใช้งาน ลองอีกครั้งหรือปิด Mosslet รุ่นเดิม"
        case .unsupported: "เซฟนี้มาจากเกมเวอร์ชันอื่น"
        case .damaged: "อ่านไฟล์เซฟไม่ได้ เกมเก็บไฟล์เดิมไว้ให้ตรวจสอบ"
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
        guard header.version == 1 else { throw SaveIssue.unsupported }
        guard let world = try? JSONDecoder().decode(World.self, from: data) else { throw SaveIssue.damaged }
        return world
    }
    private struct Header: Decodable { let version: Int }
    public func write(_ world: World) throws { try JSONEncoder().encode(world).write(to: url, options: .atomic) }
}
