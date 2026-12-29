import Foundation

public struct Option: Encodable, Identifiable {
    public let id: String
    public let title: String
    public let detail: String
    public let cost: [String: Int]
    public let locked: String?
}

public struct Activity: Encodable, Identifiable {
    public let id: String
    public let title: String
    public var description: String
    public var options = [Option]()
}

public struct FieldGuide: Encodable {
    public let petID: UUID
    public let generation: Int
    public let coins: Int
    public let weather, season, visitor, mood, personality, favorite, habit, fear: String
    public let day: Int
    public let bond, courage: Int
    public let affinity, path: Path
    public let mark: Mark
    public let skills, inventory, friends, totals: [String: Int]
    public let decor: [String: String]
    public let owned, companions, discoveries, medals, log: [String]
    public let plot, trip, nest: TimedJob?
    public let companion, guest, illness, game: String?
    public let chapter: Int
    public let festivals: FestivalDay
    public let activities: [Activity]
    public let progress: [Int]
    public let tension: Int
    public let pattern: [Int]
    public let cells: [Int]
    public let clues: [Int]
    public let lastSection: String?
    public var choices: [Option] { activities.flatMap(\.options) }
}

public enum FieldError: String, LocalizedError {
    case unavailable
    public var errorDescription: String? {
        gameText(
            "That choice is unavailable. Check mosslet world for current options.",
            "ยังทำรายการนี้ไม่ได้ ดูตัวเลือกปัจจุบันด้วย mosslet world")
    }
}

/// Each choice describes the move and its cost alongside the implementation.
/// A write regenerates this list under the save lock before charging anything.
struct Board {
    let pet: Pet
    let land: Estate
    let now: Date
    let day: Int
    let weather: String
    let visitor: String
    let season: String
    let festivals: FestivalDay
    var pages = [Activity]()
    typealias Change = (inout Estate, inout Pet) -> String
    var moves = [String: Change]()
    static let neighbors = ["Pip", "Nori", "Sol", "Fenn"]
    static let skies = ["sun", "rain", "mist", "sun", "wind", "rain", "stars"]
    static let seasons = ["spring", "summer", "autumn", "winter"]

    init(world: World, at date: Date) {
        now = world.gameTime(date)
        pet = world.pet.observed(at: now)
        land = world.estate
        // Stable UTC day keys prevent duplicate gifts when travelling across time zones.
        day = Int(floor(now.timeIntervalSince1970 / 86400))
        let calendarDay = max(0, day)
        weather = World.sky(at: now)
        season = Self.seasons[(calendarDay / 7) % 4]
        visitor = Self.neighbors[calendarDay % 4]
        festivals = world.festivals(at: now)
        today()
        games()
        orchard()
        kitchen()
        market()
        journey()
        neighbors()
        clinic()
        celebrations()
        collection(world)
    }
    mutating func page(_ id: String, _ title: String, _ description: String) {
        pages.append(Activity(id: id, title: title, description: description))
    }
    mutating func offer(
        _ id: String, _ title: String, _ detail: String = "", cost: [String: Int] = [:],
        lock: String? = nil, _ change: @escaping Change
    ) {
        let missing = cost.keys.sorted().filter { key in
            (key == "coin" ? land.coins : land.count(key)) < cost[key, default: 0]
        }
        let price = cost.keys.sorted().map { "\(item($0)) ×\(cost[$0,default:0])" }.joined(separator: " · ")
        let blocked =
            lock ?? (missing.isEmpty ? nil : gameText("Need ", "ต้องมี ") + missing.map(item).joined(separator: ", "))
        let option = Option(
            id: id, title: title, detail: [detail, price].filter { !$0.isEmpty }.joined(separator: "  ·  "), cost: cost,
            locked: blocked)
        pages[pages.count - 1].options.append(option)
        if blocked == nil {
            moves[id] = { land, pet in
                for (key, n) in cost {
                    if key == "coin" { land.coins -= n } else { land.items[key, default: 0] -= n }
                }
                return change(&land, &pet)
            }
        }
    }
    func wait(_ job: TimedJob) -> String? {
        if job.ready <= now { return nil }
        let minutes = max(1, Int(ceil(job.ready.timeIntervalSince(now) / 60)))
        return gameText("Ready in \(minutes) min", "อีก \(minutes) นาที")
    }
    var hatch: String? {
        pet.form == nil && pet.stage(at: now) == .egg ? gameText("Hatches after 1 min", "ไข่ฟักใน 1 นาที") : nil
    }
    var perk: Path? { pet.form == nil ? nil : pet.life.leading }
    var sick: String? { pet.ailment(at: now) }
    var mood: String {
        if sick != nil { return "unwell" }
        if World.sleeping(at: now) { return "sleepy" }
        if pet.needs(at: now).min() ?? 100 < 20 { return "restless" }
        if pet.life.courage < 3 && pet.fear == pet.habitat { return "nervous" }
        return pet.life.trust >= 5 ? "delighted" : "content"
    }
    func report(_ generation: Int) -> FieldGuide {
        let r = land.round
        var clues = [Int]()
        if let r, r.kind == "dig" {
            let target = r.pattern[0] - 1
            for cell in r.moves {
                clues.append(abs((cell - 1) / 3 - target / 3) + abs((cell - 1) % 3 - target % 3))
            }
        }
        let cells = pet.life.scanned ? (0..<9).map { $0 == Int(pet.id.uuid.4) % 9 ? 1 : 0 } : []
        return FieldGuide(
            petID: pet.id, generation: generation, coins: land.coins, weather: weather, season: season,
            visitor: visitor, mood: mood, personality: pet.personality, favorite: pet.favorite.rawValue,
            habit: pet.habit, fear: pet.fear.rawValue,
            day: day, bond: pet.life.trust, courage: pet.life.courage, affinity: pet.life.affinity,
            path: pet.life.leading,
            mark: pet.life.mark, skills: pet.life.skills, inventory: land.items, friends: land.friends,
            totals: land.total, decor: land.decor,
            owned: land.owned, companions: land.companions, discoveries: land.seen, medals: land.medals, log: land.log,
            plot: land.plot, trip: land.trip, nest: land.nest, companion: land.companion, guest: land.visit(at: now),
            illness: sick, game: r?.kind, chapter: land.chapter, festivals: festivals, activities: pages,
            progress: r?.moves ?? [],
            tension: r?.tension ?? 0,
            pattern: r?.kind == "jam" || r?.kind == "fish" || (r?.kind == "train" && r?.revealed == false)
                ? r?.pattern ?? [] : [], cells: cells, clues: clues, lastSection: land.section)
    }
}

extension World {
    public static func sky(at now: Date) -> String {
        Board.skies[max(0, Int(floor(now.timeIntervalSince1970 / 86400))) % 7]
    }
    public func fieldGuide(at date: Date = Date()) -> FieldGuide { Board(world: self, at: date).report(generation) }

    mutating func perform(_ id: String, at date: Date) throws {
        let board = Board(world: self, at: date)
        guard let change = board.moves[id] else { throw FieldError.unavailable }
        var next = board.land
        var current = board.pet
        let message = change(&next, &current)
        for key in ["fishWins", "digWins", "trainWins"] where next.total[key] != board.land.total[key] {
            next.dates["goal-" + key] = board.day
        }
        next.total[id, default: 0] += 1
        next.last = board.now
        next.section = board.pages.first { $0.options.contains { $0.id == id } }?.id
        next.remember(message)
        estate = next
        pet = current
    }
}

public func item(_ key: String) -> String {
    switch key {
    case "jam": gameText("Moon jam", "แยมจันทร์")
    case "acorn": gameText("Glass acorn", "ลูกโอ๊กแก้ว")
    case "pearl": gameText("Singing pearl", "ไข่มุกร้องเพลง")
    case "kite": gameText("Silk kite", "ว่าวไหม")
    case "meteor": gameText("Meteor shard", "เศษดาวตก")
    case "coin": gameText("Coins", "เหรียญ")
    case "seed": gameText("Pip seed", "เมล็ดพิป")
    case "moonseed": gameText("Moonseed", "เมล็ดจันทร์")
    case "fruit": gameText("Sun pear", "สาลี่แดด")
    case "moonfruit": gameText("Moonfruit", "ผลจันทร์")
    case "fish": gameText("River fish", "ปลาน้ำจืด")
    case "herb": gameText("Mint", "สะระแหน่")
    case "wood": gameText("Wood", "ไม้")
    case "gem": gameText("Crystal", "ผลึก")
    case "pie": gameText("Pear pie", "พายสาลี่")
    case "soup": gameText("Fish soup", "ซุปปลา")
    case "tonic": gameText("Mint tonic", "ยามินต์")
    case "fuel": gameText("Stardust", "ฝุ่นดาว")
    case "shell": gameText("Shell", "เปลือกหอย")
    case "egg": gameText("Mystery egg", "ไข่ปริศนา")
    case "lamp": gameText("Firefly lamp", "โคมหิ่งห้อย")
    case "bench": gameText("Cedar bench", "ม้านั่งไม้")
    case "mill": gameText("Windmill", "กังหันลม")
    case "net": gameText("Silk net", "ตาข่ายไหม")
    case "boat": gameText("Reed boat", "เรือกก")
    case "lens": gameText("Telescope", "กล้องดูดาว")
    case "grove": gameText("Amber Grove", "ป่าอำพัน")
    case "reef": gameText("Glass Reef", "แนวปะการังแก้ว")
    case "peak": gameText("Kite Peak", "ยอดเขาว่าว")
    case "moon": gameText("Honey Moon", "จันทร์น้ำผึ้ง")
    case "sun": gameText("Sunny", "แดดออก")
    case "rain": gameText("Rain", "ฝนตก")
    case "mist": gameText("Mist", "หมอก")
    case "wind": gameText("Wind", "ลมแรง")
    case "stars": gameText("Star shower", "ฝนดาวตก")
    case "spring": gameText("Spring", "ใบไม้ผลิ")
    case "summer": gameText("Summer", "ฤดูร้อน")
    case "autumn": gameText("Autumn", "ใบไม้ร่วง")
    case "winter": gameText("Winter", "ฤดูหนาว")
    case "unwell": gameText("Under the weather", "ไม่สบาย")
    case "sleepy": gameText("Sleepy", "ง่วง")
    case "restless": gameText("Restless", "กระสับกระส่าย")
    case "nervous": gameText("Nervous", "กังวล")
    case "delighted": gameText("Delighted", "ร่าเริง")
    case "content": gameText("Content", "อารมณ์ดี")
    case "glowbug": gameText("Glowbug", "หิ่งห้อย")
    case "puff": gameText("Cloud puff", "ปุยเมฆ")
    case "minnow": gameText("Star minnow", "ปลาดาวน้อย")
    case "dust": gameText("Dust spots", "จุดฝุ่น")
    case "chill": gameText("River chills", "ไข้หนาว")
    default: key
    }
}
