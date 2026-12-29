import Foundation

public enum GameAction {
    case care(Care)
    case breed(UUID)
    case explore(String)
}

public enum GameConflict: String, LocalizedError {
    case stillAnEgg, notAdult, unknownMate, petChanged
    public var errorDescription: String? {
        switch self {
        case .stillAnEgg:
            gameText("Wait for the egg to hatch before feeding your pet.", "ไข่ยังไม่ฟัก ให้อาหารได้เมื่อเข้าสู่วัยเด็ก")
        case .notAdult: gameText("Your pet needs to reach adulthood before choosing a mate.", "น้องต้องโตเต็มวัยก่อนเลือกคู่")
        case .unknownMate: gameText("That mate is unavailable for this generation.", "คู่ที่เลือกไม่อยู่ในรายชื่อของรุ่นนี้")
        case .petChanged:
            gameText(
                "A new generation has started. Please choose an activity again.",
                "รุ่นที่กำลังเลี้ยงเปลี่ยนแล้ว กรุณาเลือกกิจกรรมอีกครั้ง")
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
        let now = world.gameTime(date)
        switch action {
        case .explore(let code): try world.perform(code, at: now)
        case .care(let care):
            if case .feed = care, world.pet.stage(at: now) == .egg { throw GameConflict.stillAnEgg }
            world.act(care, at: now)
        case .breed(let mate):
            guard world.pet.stage(at: now) == .adult else { throw GameConflict.notAdult }
            guard world.breed(with: mate, at: now) else { throw GameConflict.unknownMate }
        }
        world.version = 2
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
