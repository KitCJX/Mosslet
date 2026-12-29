import Foundation
import PetLife

struct Traits: Encodable {
    let color: String
    let eyes: String
    init(_ genes: Genes) {
        color = String(describing: genes.fur)
        eyes = String(describing: genes.eyes)
    }
}
struct Visitor: Encodable {
    let id: UUID
    let name: String
    let mark: Mark
    let affinity: Path
    let compatible: Bool
    let habitat: Habitat
    let genes: Traits
    init(_ mate: Mate, with pet: Pet) {
        mark = mate.mark
        affinity = mate.affinity
        compatible = mate.matches(pet)
        id = mate.id
        name = mate.name
        habitat = mate.form.habitat
        genes = Traits(mate.genes)
    }
}
struct Record: Encodable {
    let id: UUID
    let generation: Int
    let bornAt: Date
    let stage: String
    let form: String?
    let adultName: String?
    let story: Story
    let habitat: Habitat
    let genes: Traits
    let habitatSeconds: [String: Double]
    let meals: [String: Int]
    let plays: Int
    let cleans: Int

    init(_ pet: Pet, generation: Int, at date: Date) {
        id = pet.id
        self.generation = generation
        bornAt = pet.born
        stage = String(describing: pet.stage(at: date))
        form = pet.form?.title
        adultName = pet.adultName
        story = pet.life
        habitat = pet.habitat
        genes = Traits(pet.genes)
        habitatSeconds = Dictionary(
            uniqueKeysWithValues: Habitat.allCases.map { ($0.rawValue, pet.residence[$0, default: 0]) })
        meals = Dictionary(uniqueKeysWithValues: Food.allCases.map { ($0.rawValue, pet.meals[$0, default: 0]) })
        plays = pet.playCount
        cleans = pet.cleanCount
    }
    var details: String {
        let stays = Habitat.allCases.map {
            "\($0.title) \(Int((habitatSeconds[$0.rawValue] ?? 0) / 60)) \(gameText("min", "นาที"))"
        }
        let diet = Food.allCases.map {
            gameText("\($0.title) × \(meals[$0.rawValue] ?? 0)", "\($0.title) \(meals[$0.rawValue] ?? 0) มื้อ")
        }
        return
            "\(gameText("Generation", "รุ่น")) \(generation) · \(adultName ?? stage) · \(genes.color)/\(genes.eyes)\n  \((stays + diet).joined(separator: " · ")) · \(gameText("Play", "เล่น")) \(plays) · \(gameText("Clean", "เช็ดบ้าน")) \(cleans)"
    }
}
private struct Status: Encodable {
    let pet: Record
    let fullness, happiness, cleanliness: Int
    let sleeping: Bool
    let nextStageAt: Date?
}
private struct Species: Encodable {
    let habitat: Habitat
    let food: Food
    let discovered: Bool
    let name: String?
}
private struct Journal: Encodable {
    let species: [Species]
    let records: [Record]
}
private struct FamilyEntry: Encodable {
    let parent: Record
    let mate: Visitor
    let childID: UUID
    let pairedAt: Date
}
private struct Lineage: Encodable {
    let current: Record
    let generations: [FamilyEntry]
}

enum Report: String, CaseIterable {
    case status, journal, family, mates

    func printResult(_ world: World, at date: Date, json: Bool) throws {
        func emit<T: Encodable>(_ output: T, _ text: @autoclosure () -> String) throws {
            if json {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
                print(String(decoding: try encoder.encode(output), as: UTF8.self))
            } else {
                print(text())
            }
        }

        let pet = world.pet.observed(at: date)
        let current = Record(pet, generation: world.generation, at: date)
        switch self {
        case .status:
            let n = pet.needs(at: date)
            let result = Status(
                pet: current, fullness: n[0], happiness: n[1], cleanliness: n[2],
                sleeping: World.sleeping(at: date), nextStageAt: pet.nextStageDate(at: date))
            let next =
                result.nextStageAt.map { time in
                    let minutes = max(1, Int(ceil(time.timeIntervalSince(date) / 60)))
                    return gameText(" · Next stage in \(minutes) min", " · เปลี่ยนวัยใน \(minutes) นาที")
                } ?? ""
            let period = result.sleeping ? gameText("Bedtime", "เวลานอน") : gameText("Daytime", "กลางวัน")
            let needs = gameText(
                "Fullness \(n[0])% · Happiness \(n[1])% · Cleanliness \(n[2])%",
                "ความอิ่ม \(n[0])% · ความสุข \(n[1])% · ความสะอาด \(n[2])%")
            try emit(
                result,
                """
                \(gameText("Generation", "รุ่น")) \(world.generation) · \(pet.adultName ?? pet.stage(at: date).title) · \(pet.habitat.title) · \(period)\(next)
                \(needs)
                \(pet.genes.fur.title) · \(pet.genes.eyes.title)
                """)
        case .journal:
            let known = Set(world.records(at: date).compactMap(\.form))
            let species = Form.allCases.map {
                Species(
                    habitat: $0.habitat, food: $0.food,
                    discovered: known.contains($0), name: known.contains($0) ? $0.title : nil)
            }
            let records =
                world.family.enumerated().map { Record($1.parent, generation: $0 + 1, at: $1.hatched) } + [current]
            let hints = species.map {
                "  \($0.name ?? gameText("Undiscovered", "ยังไม่ค้นพบ")) · \($0.habitat.title) + \($0.food.title)"
            }
            try emit(
                Journal(species: species, records: records),
                ([gameText("Species journal · \(known.count)/6", "สมุดสายพันธุ์ · \(known.count)/6")] + hints
                    + records.map(\.details)).joined(separator: "\n"))
        case .family:
            let generations = world.family.enumerated().map { index, entry in
                FamilyEntry(
                    parent: Record(entry.parent, generation: index + 1, at: entry.hatched),
                    mate: Visitor(entry.mate, with: entry.parent), childID: entry.childID, pairedAt: entry.hatched)
            }
            let parents = generations.map {
                "\($0.parent.details)\n  \(gameText("Mate", "คู่")) \($0.mate.name) (\($0.mate.genes.color)/\($0.mate.genes.eyes)) → \(gameText("Generation", "รุ่น")) \($0.parent.generation+1)"
            }
            try emit(
                Lineage(current: current, generations: generations),
                (parents + [current.details]).joined(separator: "\n"))
        case .mates:
            let visitors = world.availableMates(at: date).map { Visitor($0, with: pet) }
            try emit(
                visitors,
                visitors.isEmpty
                    ? gameText("Mates will be available when your pet reaches adulthood.", "เมื่อโตเต็มวัยจะมีคู่ให้เลือก")
                    : visitors.map {
                        "\($0.id.uuidString)  \($0.name) · \($0.habitat.title) · \($0.genes.color)/\($0.genes.eyes) · \($0.mark.title) · \($0.affinity.title) \($0.compatible ? "♥" : "")"
                    }.joined(separator: "\n"))
        }
    }
}

func printWorld(_ world: World, at date: Date, json: Bool, section: String?) throws {
    let guide = world.fieldGuide(at: date)
    let pages = guide.activities.filter { section == nil || $0.id == section }
    guard !pages.isEmpty else {
        throw Usage(gameText("Choose a section from mosslet world.", "เลือกหน้าจาก mosslet world"))
    }
    if json {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try section == nil ? encoder.encode(guide) : encoder.encode(pages[0])
        print(String(decoding: data, as: UTF8.self))
        return
    }
    print("Mosslet · \(guide.coins) \(item("coin")) · \(item(guide.season)) · \(item(guide.weather))")
    print(
        guide.inventory.keys.sorted().filter { guide.inventory[$0, default: 0] > 0 }.map {
            "\(item($0)) ×\(guide.inventory[$0,default:0])"
        }.joined(separator: " · "))
    if let event = guide.log.first { print("★ \(event)") }
    print(
        gameText(
            "Use mosslet do <action> for a move, or mosslet world <section> to focus.",
            "ใช้ mosslet do <action> เพื่อเล่น หรือ mosslet world <section> เพื่อดูเฉพาะหน้า"))
    for page in pages {
        print("\n[\(page.id)] \(page.title)\n\(page.description)")
        for choice in page.options {
            let reason = choice.locked.map { "  [\($0)]" } ?? ""
            print("  \(choice.id)   \(choice.title)  \(choice.detail)\(reason)")
        }
    }
    if section == "atlas" || section == nil {
        print((guide.owned + guide.companions + guide.medals + guide.discoveries).map(item).joined(separator: " · "))
        print(guide.log.prefix(6).joined(separator: "\n"))
    }
}
