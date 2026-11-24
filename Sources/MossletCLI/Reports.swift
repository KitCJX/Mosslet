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
    let habitat: Habitat
    let genes: Traits
    init(_ mate: Mate) {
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
        habitat = pet.habitat
        genes = Traits(pet.genes)
        habitatSeconds = Dictionary(
            uniqueKeysWithValues: Habitat.allCases.map { ($0.rawValue, pet.residence[$0, default: 0]) })
        meals = Dictionary(uniqueKeysWithValues: Food.allCases.map { ($0.rawValue, pet.meals[$0, default: 0]) })
        plays = pet.playCount
        cleans = pet.cleanCount
    }
    var details: String {
        let stays = Habitat.allCases.map { "\($0.title) \(Int((habitatSeconds[$0.rawValue] ?? 0) / 60)) นาที" }
        let diet = Food.allCases.map { "\($0.title) \(meals[$0.rawValue] ?? 0) มื้อ" }
        return
            "รุ่น \(generation) · \(form ?? stage) · \(genes.color)/\(genes.eyes)\n  \((stays + diet).joined(separator: " · ")) · เล่น \(plays) · เช็ดบ้าน \(cleans)"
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
                result.nextStageAt.map { " · เปลี่ยนวัยใน \(max(1, Int(ceil($0.timeIntervalSince(date)/60)))) นาที" } ?? ""
            try emit(
                result,
                "รุ่น \(world.generation) · \(pet.form?.title ?? pet.stage(at: date).title) · \(pet.habitat.title) · \(result.sleeping ? "เวลานอน" : "กลางวัน")\(next)\nความอิ่ม \(n[0])% · ความสุข \(n[1])% · ความสะอาด \(n[2])%\n\(pet.genes.fur.title) · \(pet.genes.eyes.title)"
            )
        case .journal:
            let known = Set(world.records(at: date).compactMap(\.form))
            let species = Form.allCases.map {
                Species(
                    habitat: $0.habitat, food: $0.food,
                    discovered: known.contains($0), name: known.contains($0) ? $0.title : nil)
            }
            let records =
                world.family.enumerated().map { Record($1.parent, generation: $0 + 1, at: $1.hatched) } + [current]
            let hints = species.map { "  \($0.name ?? "ยังไม่ค้นพบ") · \($0.habitat.title) + \($0.food.title)" }
            try emit(
                Journal(species: species, records: records),
                (["สมุดสายพันธุ์ · \(known.count)/6"] + hints + records.map(\.details)).joined(separator: "\n"))
        case .family:
            let generations = world.family.enumerated().map { index, entry in
                FamilyEntry(
                    parent: Record(entry.parent, generation: index + 1, at: entry.hatched),
                    mate: Visitor(entry.mate), childID: entry.childID, pairedAt: entry.hatched)
            }
            let parents = generations.map {
                "\($0.parent.details)\n  คู่ \($0.mate.name) (\($0.mate.genes.color)/\($0.mate.genes.eyes)) → รุ่น \($0.parent.generation+1)"
            }
            try emit(
                Lineage(current: current, generations: generations),
                (parents + [current.details]).joined(separator: "\n"))
        case .mates:
            let visitors = world.availableMates(at: date).map(Visitor.init)
            try emit(
                visitors,
                visitors.isEmpty
                    ? "เมื่อโตเต็มวัยจะมีคู่ให้เลือก"
                    : visitors.map {
                        "\($0.id.uuidString)  \($0.name) · \($0.habitat.title) · \($0.genes.color)/\($0.genes.eyes)"
                    }.joined(separator: "\n"))
        }
    }
}
