import Foundation
import XCTest

@testable import PetLife

final class LifeTests: XCTestCase {
    let start = Date(timeIntervalSince1970: 1_750_000_000)
    func hours(_ count: Double) -> Date { start.addingTimeInterval(count * 3600) }

    func testRealTimeStagesAndSafeTravel() {
        let world = World(at: start)
        XCTAssertEqual(world.pet.stage(at: start), .egg)
        XCTAssertEqual(world.pet.stage(at: start.addingTimeInterval(59)), .egg)
        XCTAssertEqual(world.pet.stage(at: start.addingTimeInterval(60)), .baby)
        XCTAssertEqual(world.pet.stage(at: hours(8)), .baby)
        XCTAssertEqual(world.pet.stage(at: hours(24)), .young)
        let returned = world.pet.observed(at: hours(48))
        XCTAssertEqual(returned.id, world.pet.id)
        XCTAssertEqual(returned.stage(at: hours(48)), .young)
        XCTAssertEqual(returned.needs(at: hours(48)), [0, 0, 0])
        XCTAssertEqual(returned, returned.observed(at: hours(48)))
        XCTAssertEqual(returned, returned.observed(at: hours(46)))
        XCTAssertEqual(world.pet.stage(at: hours(72)), .adult)
        XCTAssertEqual(world.pet.observed(at: hours(24 * 365)).residence[.meadow], 72 * 3600)
    }

    func testEveryFormCorrespondsToRecordedDietAndResidence() {
        for form in Form.allCases {
            var world = World(at: start)
            world.act(.move(form.habitat), at: hours(1))
            world.act(.feed(form.food), at: hours(2))
            let adult = world.pet.observed(at: hours(72))
            XCTAssertEqual(adult.form, form)
            XCTAssertGreaterThanOrEqual(adult.residence[form.habitat] ?? 0, 71 * 3600)
            XCTAssertEqual(adult.meals[form.food], 1)
            world.act(.move(.sky), at: hours(85))
            world.act(.feed(.leaf), at: hours(86))
            XCTAssertEqual(world.pet.form, form)
            XCTAssertEqual(world.pet.residence, adult.residence)
            XCTAssertEqual(world.pet.meals, adult.meals)
        }
    }

    func testTiesUseDocumentedOrderAndPreAdultCutoff() {
        var world = World(at: start)
        world.act(.feed(.leaf), at: start)  // egg
        world.act(.feed(.leaf), at: hours(1))
        world.act(.feed(.berry), at: hours(2))
        world.act(.move(.sky), at: hours(36))
        world.act(.feed(.leaf), at: hours(72))
        XCTAssertEqual(world.pet.form, .berryBun)
        XCTAssertEqual(world.pet.meals, [.berry: 1, .leaf: 1])
        XCTAssertEqual(world.pet.residence, [.sky: 36 * 3600, .meadow: 36 * 3600])
    }

    func testRepeatedReadsAndInteractionsDoNotChargeOfflineTimeTwice() {
        var world = World(at: start)
        world.act(.move(.water), at: hours(6))
        let before = world.pet.observed(at: hours(54))
        XCTAssertEqual(before.residence[.water], 48 * 3600)
        XCTAssertEqual(world.pet.observed(at: hours(54)), before)
        world.act(.feed(.leaf), at: hours(54))
        world.act(.play, at: hours(54))
        world.act(.clean, at: hours(54))
        XCTAssertEqual(world.pet.needs(at: hours(54)), [100, 100, 100])
        XCTAssertEqual(world.pet.residence, before.residence)
    }

    func testSleepUsesLocalHourIncludingOvernightBoundaries() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Bangkok")!
        let midnight = cal.startOfDay(for: start)
        for (hour, asleep) in [(0, true), (6, true), (7, false), (21, false), (22, true), (23, true)] {
            XCTAssertEqual(World.sleeping(at: midnight.addingTimeInterval(Double(hour) * 3600), calendar: cal), asleep)
        }
    }

    func testInheritanceHasAllFourIndependentCombinations() {
        let a = Genes(.moss, .round)
        let b = Genes(.lilac, .sparkle)
        XCTAssertEqual(a.child(with: b, ownFur: true, ownEyes: true), a)
        XCTAssertEqual(a.child(with: b, ownFur: false, ownEyes: false), b)
        XCTAssertEqual(a.child(with: b, ownFur: true, ownEyes: false), Genes(.moss, .sparkle))
        XCTAssertEqual(a.child(with: b, ownFur: false, ownEyes: true), Genes(.lilac, .round))
    }

    func testThreeGenerationsPersistAndOldPairingCannotBeRetried() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        var file: SaveFile? = try SaveFile(directory: directory)
        var world = try XCTUnwrap(file).loadOrCreate(at: start)
        XCTAssertFalse(world.breed(with: world.partners[0].id, at: hours(71)))
        for gen in 1...2 {
            let birth = hours(72 * Double(gen))
            let mate = world.partners[gen - 1]
            let parent = world.pet
            XCTAssertFalse(world.breed(with: UUID(), at: birth))
            XCTAssertTrue(world.breed(with: mate.id, at: birth))
            XCTAssertEqual(world.generation, gen + 1)
            XCTAssertTrue([parent.genes.fur, mate.genes.fur].contains(world.pet.genes.fur))
            XCTAssertTrue([parent.genes.eyes, mate.genes.eyes].contains(world.pet.genes.eyes))
            XCTAssertEqual(world.family.last?.parent.id, parent.id)
            XCTAssertEqual(world.family.last?.mate, mate)
            XCTAssertEqual(world.family.last?.childID, world.pet.id)
            XCTAssertFalse(world.breed(with: mate.id, at: birth))
            try file?.write(world)
            file = nil
            file = try SaveFile(directory: directory)
            XCTAssertEqual(try file?.loadOrCreate(at: birth), world)
        }
        XCTAssertEqual(world.family[0].childID, world.family[1].parent.id)
    }

    func testExistingSaveIsNeverReplacedOnLoadFailureOrConcurrentOpen() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = try SaveFile(directory: directory)
        XCTAssertThrowsError(try SaveFile(directory: directory))
        for bytes in [Data("broken".utf8), Data("{\"version\":2}".utf8)] {
            try bytes.write(to: file.url)
            XCTAssertThrowsError(try file.loadOrCreate(at: start))
            XCTAssertEqual(try Data(contentsOf: file.url), bytes)
        }
    }
}
