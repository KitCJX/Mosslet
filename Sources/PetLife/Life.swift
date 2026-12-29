import Foundation

public enum Habitat: String, Codable, CaseIterable {
    case meadow, water, sky
    public var title: String {
        switch self {
        case .meadow: gameText("Meadow", "ทุ่งหญ้า")
        case .water: gameText("Water", "ริมน้ำ")
        case .sky: gameText("Sky", "ฟากฟ้า")
        }
    }

}
public enum Food: String, Codable, CaseIterable {
    case berry, leaf
    public var title: String { self == .berry ? gameText("Berry", "เบอร์รี") : gameText("Leaf", "ใบอ่อน") }
}
public enum Stage: Int, CaseIterable {
    case egg, baby, young, adult
    public var title: String {
        switch self {
        case .egg: gameText("Egg", "ไข่")
        case .baby: gameText("Baby", "วัยเด็ก")
        case .young: gameText("Juvenile", "วัยรุ่น")
        case .adult: gameText("Adult", "โตเต็มวัย")
        }
    }
}
public enum Form: Int, Codable, CaseIterable {
    case berryBun, leafCub, otter, axolotl, finch, moth
    public var habitat: Habitat { Habitat.allCases[rawValue / 2] }
    public var food: Food { Food.allCases[rawValue % 2] }
    public var title: String {
        switch self {
        case .berryBun: gameText("Berry Bunny", "กระต่ายเบอร์รี")
        case .leafCub: gameText("Tea Bear", "หมีใบชา")
        case .otter: gameText("Coral Otter", "นากปะการัง")
        case .axolotl: gameText("Lotus Axolotl", "แอกโซใบบัว")
        case .finch: gameText("Dawn Finch", "นกอรุณ")
        case .moth: gameText("Cloud Moth", "ผีเสื้อเมฆ")
        }
    }
}
public enum Fur: Int, Codable, CaseIterable {
    case moss, apricot, lilac, lagoon
    public var title: String {
        switch self {
        case .moss: gameText("Moss green", "เขียวมอส")
        case .apricot: gameText("Apricot", "ส้มพีช")
        case .lilac: gameText("Lilac", "ม่วงไลแลค")
        case .lagoon: gameText("Lagoon blue", "ฟ้าลากูน")
        }
    }
}
public enum Eyes: Int, Codable, CaseIterable {
    case round, sparkle, mellow
    public var title: String {
        switch self {
        case .round: gameText("Round eyes", "ตากลม")
        case .sparkle: gameText("Starry eyes", "ตาดาว")
        case .mellow: gameText("Smiling eyes", "ตาหยี")
        }
    }
}
public struct Genes: Codable, Equatable {
    public var fur: Fur
    public var eyes: Eyes
    public init(_ fur: Fur, _ eyes: Eyes) {
        self.fur = fur
        self.eyes = eyes
    }
    public func child(with mate: Genes, ownFur: Bool, ownEyes: Bool) -> Genes {
        Genes(ownFur ? fur : mate.fur, ownEyes ? eyes : mate.eyes)
    }
}
public struct Mate: Codable, Identifiable, Equatable {
    public let id: UUID
    public let form: Form
    public let genes: Genes
    public var name: String { form.title }
}
public struct Pet: Codable, Identifiable, Equatable {
    public static let hatchAge: TimeInterval = 60
    public static let youngAge: TimeInterval = 24 * 3600
    public static let adultAge: TimeInterval = 72 * 3600
    public let id: UUID
    public let born: Date
    public let genes: Genes
    var story: Story?
    public private(set) var habitat: Habitat
    public private(set) var settled: Date
    public private(set) var residence: [Habitat: TimeInterval] = [:]
    public private(set) var meals: [Food: Int] = [:]
    public private(set) var form: Form?
    public private(set) var fed: Date
    public private(set) var played: Date
    public private(set) var cleaned: Date
    public private(set) var playCount = 0
    public private(set) var cleanCount = 0

    init(at time: Date, genes: Genes, habitat: Habitat) {
        id = UUID()
        born = time
        self.genes = genes
        self.habitat = habitat
        settled = time
        fed = time
        played = time
        cleaned = time
    }
    public func stage(at now: Date) -> Stage {
        let age = max(now, settled).timeIntervalSince(born)
        if age >= Self.adultAge { return .adult }
        if age >= Self.youngAge { return .young }
        return age >= Self.hatchAge ? .baby : .egg
    }
    public func needs(at now: Date) -> [Int] {
        let time = max(now, settled)
        return [(fed, 12.0), (played, 24.0), (cleaned, 36.0)].map { last, hours in
            Int((100 * (1 - max(0, time.timeIntervalSince(last)) / (hours * 3600))).clamped(to: 0...100).rounded())
        }
    }
    public func observed(at now: Date) -> Pet {
        var pet = self
        pet.advance(to: now)
        return pet
    }
    mutating func advance(to date: Date) {
        let now = max(date, settled)
        let adultTime = born.addingTimeInterval(Self.adultAge)
        let interval = max(0, min(now, adultTime).timeIntervalSince(settled))
        if interval > 0 { residence[habitat, default: 0] += interval }
        settled = now
        if form == nil, now >= adultTime {
            let dominant = Habitat.allCases.reduce(Habitat.meadow) {
                residence[$1, default: 0] > residence[$0, default: 0] ? $1 : $0
            }
            let food: Food = meals[.leaf, default: 0] > meals[.berry, default: 0] ? .leaf : .berry
            life.adult = life.leading
            form = Form.allCases.first { $0.habitat == dominant && $0.food == food }
        }
    }
    mutating func feed(_ food: Food) {
        guard stage(at: settled) != .egg else { return }
        if food == favorite { bond() }
        life.snacks[food.rawValue, default: 0] += 1
        if Calendar.current.component(.hour, from: settled) < 12 { life.mornings += 1 } else { life.evenings += 1 }
        fed = settled
        if form == nil { meals[food, default: 0] += 1 }
    }
    mutating func move(_ destination: Habitat) { habitat = destination }
    mutating func play() {
        played = settled
        playCount += 1
    }
    mutating func clean() {
        cleaned = settled
        cleanCount += 1
    }
}

extension Double {
    fileprivate func clamped(to range: ClosedRange<Double>) -> Double {
        min(range.upperBound, max(range.lowerBound, self))
    }
}
public struct Family: Codable, Identifiable, Equatable {
    public var id: UUID { childID }
    public let parent: Pet
    public let mate: Mate
    public let childID: UUID
    public let hatched: Date
}
public enum Care: Equatable {
    case feed(Food)
    case move(Habitat)
    case play, clean
}
public struct World: Codable, Equatable {
    public internal(set) var version: Int
    var land: Estate?
    public internal(set) var pet: Pet
    public private(set) var partners: [Mate]
    public private(set) var family: [Family] = []
    public var generation: Int { family.count + 1 }
    public init(at now: Date = Date()) {
        version = 2
        let genes = Genes(.moss, .round)
        pet = Pet(at: now, genes: genes, habitat: .meadow)
        partners = Self.visitors(for: genes)
    }
    private static func visitors(for genes: Genes) -> [Mate] {
        let colors = Fur.allCases.filter { $0 != genes.fur }.shuffled()
        let eyes = Eyes.allCases.filter { $0 != genes.eyes }.shuffled()
        return Form.allCases.shuffled().prefix(2).enumerated().map { index, form in
            Mate(id: UUID(), form: form, genes: Genes(colors[index], eyes[index]))
        }
    }
    public mutating func act(_ care: Care, at now: Date) {
        pet.advance(to: gameTime(now))
        switch care {
        case .feed(let food): pet.feed(food)
        case .move(let place): pet.move(place)
        case .play: pet.play()
        case .clean: pet.clean()
        }
        discoverSurprises(care, at: pet.settled)
    }
    @discardableResult
    public mutating func breed(with id: UUID, at now: Date) -> Bool {
        guard let mate = partners.first(where: { $0.id == id }), pet.stage(at: now) == .adult else { return false }
        pet.advance(to: gameTime(now))
        let genes = pet.genes.child(with: mate.genes, ownFur: .random(), ownEyes: .random())
        let child = Pet(at: pet.settled, genes: genes, habitat: pet.habitat)
        family.append(Family(parent: pet, mate: mate, childID: child.id, hatched: child.born))
        pet = child
        startGeneration(with: mate, parent: family[family.count - 1].parent)
        partners = Self.visitors(for: genes)
        return true
    }
    public static func sleeping(at date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour < 7 || hour >= 22
    }
}
