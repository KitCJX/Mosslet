import Foundation

public enum GameAction {
    case care(Care)
    case breed(UUID)
}

public enum GameConflict: String, LocalizedError {
    case stillAnEgg, notAdult, unknownMate, petChanged
    public var errorDescription: String? {
        switch self {
        case .stillAnEgg: "ไข่ยังไม่ฟัก ให้อาหารได้เมื่อเข้าสู่วัยเด็ก"
        case .notAdult: "น้องต้องโตเต็มวัยก่อนเลือกคู่"
        case .unknownMate: "คู่ที่เลือกไม่อยู่ในรายชื่อของรุ่นนี้"
        case .petChanged: "รุ่นที่กำลังเลี้ยงเปลี่ยนแล้ว กรุณาเลือกกิจกรรมอีกครั้ง"
        }
    }
}

/// A short exclusive transaction owns the save from read through atomic replacement.
public struct GameService {
    public static var defaultDirectory: URL {
        if let path = ProcessInfo.processInfo.environment["MOSSLET_SAVE_DIRECTORY"] {
            return URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Mosslet", isDirectory: true)
    }
    public let directory: URL
    public init(directory: URL = Self.defaultDirectory) { self.directory = directory }

    public func read(at date: Date = Date()) throws -> World {
        let file = try SaveFile(directory: directory, lockTimeout: 1)
        return try file.loadOrCreate(at: date)
    }

    @discardableResult
    public func perform(_ action: GameAction, for petID: UUID? = nil, at date: Date = Date()) throws -> World {
        let file = try SaveFile(directory: directory, lockTimeout: 1)
        var world = try file.loadOrCreate(at: date)
        guard petID == nil || world.pet.id == petID else { throw GameConflict.petChanged }
        switch action {
        case .care(let care):
            if case .feed = care, world.pet.stage(at: date) == .egg { throw GameConflict.stillAnEgg }
            world.act(care, at: date)
        case .breed(let mate):
            guard world.pet.stage(at: date) == .adult else { throw GameConflict.notAdult }
            guard world.breed(with: mate, at: date) else { throw GameConflict.unknownMate }
        }
        try file.write(world)
        return world
    }
}

extension World {
    public func records(at date: Date) -> [Pet] { family.map(\.parent) + [pet.observed(at: date)] }
    public func availableMates(at date: Date) -> [Mate] { pet.stage(at: date) == .adult ? partners : [] }
}

extension Pet {
    public func nextStageDate(at date: Date) -> Date? {
        switch stage(at: date) {
        case .egg: born.addingTimeInterval(Self.hatchAge)
        case .baby: born.addingTimeInterval(Self.youngAge)
        case .young: born.addingTimeInterval(Self.adultAge)
        case .adult: nil
        }
    }
}
