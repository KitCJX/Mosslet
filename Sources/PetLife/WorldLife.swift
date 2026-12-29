import Foundation

/// The base animal comes from habitat and food. Its adult specialty comes from experiences.
public enum Path: String, Codable, CaseIterable {
    case wild, bloom, tide, ember, comet, echo, prism, hearth, lunar

    public var title: String {
        switch self {
        case .wild: gameText("Wild", "ธรรมชาติ")
        case .bloom: gameText("Bloom", "ดอกไม้")
        case .tide: gameText("Tide", "สายน้ำ")
        case .ember: gameText("Ember", "เปลวไฟ")
        case .comet: gameText("Comet", "ดาวหาง")
        case .echo: gameText("Echo", "เสียงสะท้อน")
        case .prism: gameText("Prism", "ปริซึม")
        case .hearth: gameText("Hearth", "ไออุ่น")
        case .lunar: gameText("Lunar", "แสงจันทร์")
        }
    }

    public var hint: String {
        switch self {
        case .wild: gameText("No leading skill · extra forage", "ไม่มีทักษะนำ · เก็บของได้เพิ่ม")
        case .bloom: gameText("Harvest or eat fruit · double crops", "เก็บเกี่ยวหรือกินผลไม้ · ผลผลิตสองเท่า")
        case .tide: gameText("Catch fish · two fish per catch", "ตกปลา · ได้ปลาสองตัว")
        case .ember: gameText("Cook meals · extra coins when cooking", "ทำอาหาร · ได้เหรียญเพิ่มเมื่อทำอาหาร")
        case .comet: gameText("Return from trips · faster expeditions", "กลับจากสำรวจ · เดินทางเร็วขึ้น")
        case .echo: gameText("Win training · double training coins", "ฝึกสำเร็จ · เหรียญฝึกสองเท่า")
        case .prism: gameText("Find treasure · extra crystals", "หาสมบัติ · ได้ผลึกเพิ่ม")
        case .hearth: gameText("Give gifts · closer friendships", "ให้ของขวัญ · สนิทกับเพื่อนเร็วขึ้น")
        case .lunar:
            gameText(
                "Eat moonfruit or hatch a companion · rare seeds on trips", "กินผลจันทร์หรือฟักเพื่อน · ได้เมล็ดจันทร์จากการเดินทาง"
            )
        }
    }
}

public enum Mark: String, Codable, CaseIterable {
    case plain, freckles, stripe, heart
    public var title: String {
        switch self {
        case .plain: gameText("Plain", "สีพื้น")
        case .freckles: gameText("Freckles", "กระ")
        case .stripe: gameText("Stripes", "ลายทาง")
        case .heart: gameText("Heart", "หัวใจ")
        }
    }
}

public struct Story: Codable, Equatable {
    public var mark = Mark.plain
    public var affinity = Path.wild
    public var skills = [String: Int]()
    public var adult: Path?
    public var courage = 0
    public var trust = 0
    public var snacks = [String: Int]()
    public var mornings = 0
    public var evenings = 0
    public var illness: String?
    public var scanned = false
    public var rested: Date?
    public var leading: Path {
        if let adult { return adult }
        var best = 1
        var path = Path.wild
        for p in Path.allCases where p != .wild {
            let score = skills[p.rawValue, default: 0] + (affinity == p ? 1 : 0)
            if score > best {
                path = p
                best = score
            }
        }
        return path
    }
}

extension Pet {
    public var life: Story {
        get { story ?? Story() }
        set { story = newValue }
    }
    public var adultName: String? {
        guard let form else { return nil }
        return life.leading == .wild ? form.title : "\(life.leading.title) \(form.title)"
    }
    public var favorite: Food {
        let votes = life.snacks
        let difference = votes["berry", default: 0] - votes["leaf", default: 0]
        if difference == 0 { return id.uuid.0.isMultiple(of: 2) ? .berry : .leaf }
        return difference > 0 ? .berry : .leaf
    }
    public var fear: Habitat { Habitat.allCases[Int(id.uuid.1) % Habitat.allCases.count] }
    var gift: String {
        if life.trust >= 8 { return "moonseed" }
        if life.courage >= 3 { return "gem" }
        return ["seed", "herb", "fish"][Int(id.uuid.2) % 3]
    }
    public var personality: String {
        if life.trust >= 8 { return gameText("Affectionate", "ขี้อ้อน") }
        if life.courage >= 3 { return gameText("Brave", "กล้าหาญ") }
        return [gameText("Curious", "อยากรู้อยากเห็น"), gameText("Shy", "ขี้อาย"), gameText("Playful", "ขี้เล่น")][
            Int(id.uuid.2) % 3]
    }
    public var habit: String {
        if life.evenings == life.mornings { return gameText("Flexible", "ปรับตัวเก่ง") }
        return life.evenings > life.mornings ? gameText("Night owl", "ชอบกลางคืน") : gameText("Early bird", "ชอบตอนเช้า")
    }
    public func ailment(at date: Date) -> String? {
        if stage(at: date) == .egg { return nil }
        if let illness = life.illness { return illness }
        let since = max(life.rested ?? born, cleaned)
        if max(date, settled).timeIntervalSince(since) >= 36 * 3600 { return "dust" }
        return nil
    }
    mutating func practice(_ path: Path, points: Int = 1) {
        if form == nil && path != .wild { life.skills[path.rawValue, default: 0] += points }
    }
    mutating func bond() { life.trust = min(life.trust + 1, 100) }
}

extension Mate {
    public var mark: Mark { Mark.allCases[Int(id.uuid.2) % 4] }
    public var affinity: Path { Path.allCases[1 + Int(id.uuid.1) % 8] }
    public func matches(_ pet: Pet) -> Bool {
        form.habitat == pet.habitat || form.food == pet.favorite || affinity == pet.life.leading
    }
}

public struct TimedJob: Codable, Equatable {
    public let kind: String
    public var ready: Date
    public var boosted = false
    public var detour: String?
}

struct Round: Codable, Equatable {
    var kind: String
    var pattern: [Int]
    var moves: [Int] = []
    var tension = 0
    var revealed = false
}

public struct Estate: Codable, Equatable {
    public var coins = 18
    public var items = ["seed": 2, "herb": 1, "wood": 1]
    public var total = [String: Int]()
    public var owned = [String]()
    public var decor = [String: String]()
    public var friends = [String: Int]()
    public var dates = [String: Int]()
    public var plot: TimedJob?
    public var trip: TimedJob?
    public var nest: TimedJob?
    public var companions = [String]()
    public var companion: String?
    public var guest: String?
    public var guestUntil: Date?
    public var chapter = 0
    public var medals = [String]()
    public var seen = [String]()
    public var log = [String]()
    public var last: Date?
    public var section: String?
    public var pinnedOutfit: Occasion?
    var round: Round?

    public func count(_ key: String) -> Int { items[key, default: 0] }
    public func visit(at date: Date) -> String? { (guestUntil ?? .distantPast) > date ? guest : nil }
    mutating func grant(_ key: String, _ amount: Int = 1) {
        if key == "coin" {
            coins += amount
            return
        }
        if !seen.contains(key) { seen.append(key) }
        items[key, default: 0] += amount
    }
    mutating func remember(_ message: String) {
        log.insert(message, at: 0)
        if log.count > 12 { log.removeLast() }
    }
}

extension World {
    public var estate: Estate {
        get { land ?? Estate() }
        set { land = newValue }
    }
    public func gameTime(_ now: Date) -> Date { max(now, pet.settled, estate.last ?? .distantPast) }

    mutating func startGeneration(with mate: Mate, parent: Pet) {
        pet.life.mark = Bool.random() ? parent.life.mark : mate.mark
        pet.life.affinity = Bool.random() ? parent.life.leading : mate.affinity
        let close = mate.matches(parent)
        estate.grant(close ? "moonseed" : "seed")
        if close { pet.life.trust = 2 }
        if estate.round?.kind == "jam" {
            estate.grant("fruit")
            estate.grant("moonfruit")
        }
        estate.round = nil
        estate.remember(
            close
                ? gameText("A close match! A moonseed rests beside the egg.", "คู่เข้ากันดี ได้เมล็ดจันทร์ข้างไข่")
                : gameText("The new family brought a garden seed.", "ครอบครัวใหม่ให้เมล็ดพันธุ์"))
    }
}
