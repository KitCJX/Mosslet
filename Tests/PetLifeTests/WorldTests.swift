import Foundation
import XCTest

@testable import PetLife

final class WorldTests: XCTestCase {
    let start = Date(timeIntervalSince1970: 20000 * 86400 + 3000)
    var now: Date { start.addingTimeInterval(120) }

    func testOldGardenReadsWithoutWritingAndBacksUpExactlyOnce() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let service = GameService(directory: dir)
        let first = try service.read(at: start)
        let save = dir.appendingPathComponent("garden.json")
        let backup = dir.appendingPathComponent("garden-v1.backup.json")
        var data = try JSONSerialization.jsonObject(with: Data(contentsOf: save)) as! [String: Any]
        data["version"] = 1
        data.removeValue(forKey: "land")
        let old = try JSONSerialization.data(withJSONObject: data)
        try old.write(to: save)
        XCTAssertEqual(try service.read(at: now).pet.id, first.pet.id)
        XCTAssertThrowsError(try service.perform(.explore("harvest"), at: now))
        XCTAssertEqual(try Data(contentsOf: save), old)
        XCTAssertFalse(FileManager.default.fileExists(atPath: backup.path))
        let next = try service.perform(.explore("plant"), at: now)
        XCTAssertEqual(next.version, 2)
        XCTAssertEqual(next.pet.id, first.pet.id)
        let closed = try GameService(directory: dir).read(at: now)
        XCTAssertEqual(next, closed)
        XCTAssertThrowsError(try service.perform(.explore("plant"), at: now))
        let after = try service.perform(.explore("water"), at: now)
        XCTAssertEqual(try Data(contentsOf: backup), old)
        XCTAssertEqual(after.estate.plot?.boosted, true)
        XCTAssertEqual(after.estate.count("seed"), 1)
    }

    func testAll54AdultOutcomesFreezeAcrossTimeAndPassTraits() throws {
        var names = Set<String>()
        for form in Form.allCases {
            for path in Path.allCases {
                var w = World(at: start)
                w.act(.move(form.habitat), at: now)
                w.act(.feed(form.food), at: now)
                w.pet.practice(path, points: 2)
                w.pet.life.mark = .freckles
                let maturity = start.addingTimeInterval(Pet.adultAge)
                let adult = w.pet.observed(at: maturity)
                XCTAssertEqual(adult.form, form)
                XCTAssertEqual(adult.life.adult, path)
                names.insert(try XCTUnwrap(adult.adultName))
                try w.perform("forage", at: maturity)
                w.pet.practice(.prism, points: 90)
                XCTAssertEqual(w.pet.life.leading, path)
                let mate = w.partners[0]
                let goods = w.estate.items
                XCTAssertTrue(w.breed(with: mate.id, at: maturity))
                XCTAssertTrue([path, mate.affinity].contains(w.pet.life.affinity))
                XCTAssertTrue([Mark.freckles, mate.mark].contains(w.pet.life.mark))
                XCTAssertEqual(w.family.last?.parent.life.adult, path)
                XCTAssertEqual(goods["wood"], w.estate.count("wood"))
                XCTAssertNil(w.pet.life.adult)
                XCTAssertTrue(w.pet.life.skills.isEmpty)
            }
        }
        XCTAssertEqual(names.count, 54)
    }

    func testGardenDatesTransactionsAndCooking() throws {
        var w = World(at: start)
        try w.perform("parcel", at: now)
        let snapshot = w
        XCTAssertThrowsError(try w.perform("parcel", at: now))
        XCTAssertThrowsError(try w.perform("craft-lens", at: now))
        XCTAssertEqual(w, snapshot)
        try w.perform("plant", at: now)
        let full = try XCTUnwrap(w.estate.plot?.ready)
        try w.perform("water", at: now)
        XCTAssertThrowsError(try w.perform("water", at: now))
        let ready = try XCTUnwrap(w.estate.plot?.ready)
        XCTAssertEqual(ready.timeIntervalSince(now), full.timeIntervalSince(now) / 2)
        XCTAssertThrowsError(try w.perform("harvest", at: ready.addingTimeInterval(-1)))
        try w.perform("harvest", at: ready)
        XCTAssertThrowsError(try w.perform("harvest", at: ready))
        try w.perform("cook-pie", at: ready)
        try w.perform("eat-pie", at: ready)
        XCTAssertEqual(w.pet.meals[.berry], 1)
        XCTAssertEqual(w.pet.life.leading, .ember)
        XCTAssertEqual(w.estate.count("pie"), 0)
        try w.perform("parcel", at: now.addingTimeInterval(86400))
        XCTAssertThrowsError(try w.perform("parcel", at: now))
        XCTAssertEqual(w.pet.settled, now.addingTimeInterval(86400))
    }

    func testAllFishingPatternsAndRoundLoss() throws {
        var w = World(at: start)
        for _ in 0..<20 {
            try w.perform("fish", at: now)
            for step in ["reel", "slack", "reel", "slack", "reel"] { try w.perform(step, at: now) }
            XCTAssertNil(w.estate.round)
        }
        XCTAssertEqual(w.estate.count("fish"), 20)
        try w.perform("fish", at: now)
        for _ in 0..<6 { try w.perform("slack", at: now) }
        XCTAssertNil(w.estate.round)
        XCTAssertEqual(w.estate.total["wins"], 20)
        try w.perform("reward", at: now)
        XCTAssertEqual(w.estate.chapter, 1)
        XCTAssertThrowsError(try w.perform("reward", at: now))
    }

    func testEchoTreasureAndRestart() throws {
        var w = World(at: start)
        for _ in 0..<2 {
            try w.perform("train", at: now)
            let pattern = w.fieldGuide(at: now).pattern
            try w.perform("hide", at: now)
            XCTAssertEqual(w.fieldGuide(at: now).pattern, [])
            w = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(w))
            for n in pattern { try w.perform("note\(n)", at: now) }
        }
        XCTAssertEqual(w.pet.life.courage, 2)
        try w.perform("go-peak", at: now)
        try w.perform("dig", at: now)
        let target = try XCTUnwrap(w.estate.round?.pattern.first)
        let wrong = target == 1 ? 2 : 1
        try w.perform("dig\(wrong)", at: now)
        XCTAssertThrowsError(try w.perform("dig\(wrong)", at: now))
        try w.perform("dig\(target)", at: now)
        XCTAssertEqual(w.estate.count("gem"), 1)
        try w.perform("return", at: now.addingTimeInterval(48 * 3600))
        XCTAssertEqual(w.estate.count("gem"), 2)
        XCTAssertThrowsError(try w.perform("return", at: now.addingTimeInterval(48 * 3600)))
    }

    func testBoatIllnessMoonAndNest() throws {
        var w = World(at: start)
        for command in ["forage", "buy-wood", "buy-fish", "craft-boat", "go-reef"] { try w.perform(command, at: now) }
        XCTAssertThrowsError(try w.perform("return", at: now))
        let dock = try XCTUnwrap(w.estate.trip?.ready)
        try w.perform("return", at: dock)
        XCTAssertEqual(w.pet.ailment(at: dock), "chill")
        XCTAssertThrowsError(try w.perform("go-grove", at: dock))
        for command in ["scan", "forage", "cook-tonic"] { try w.perform(command, at: dock) }
        let cell = 1 + Int(w.pet.id.uuid.4) % 9
        try w.perform("heal\(cell%9+1)", at: dock)
        XCTAssertEqual(w.estate.count("tonic"), 1)
        try w.perform("heal\(cell)", at: dock)
        XCTAssertNil(w.pet.ailment(at: dock))
        w.estate.grant("gem", 3)
        for command in ["craft-lens", "craft-fuel", "go-moon"] { try w.perform(command, at: dock) }
        let back = try XCTUnwrap(w.estate.trip?.ready)
        try w.perform("return", at: back)
        try w.perform("nest", at: back)
        XCTAssertThrowsError(try w.perform("hatch", at: back))
        try w.perform("hatch", at: back.addingTimeInterval(600))
        XCTAssertEqual(w.estate.companions.count, 1)
        XCTAssertEqual(w.generation, 1)
        // Two trips tie the hatch at two points. The first listed path wins.
        XCTAssertEqual(w.pet.life.leading, .comet)
        w.estate.grant("moonfruit")
        try w.perform("eat-moonfruit", at: back.addingTimeInterval(601))
        XCTAssertEqual(w.pet.life.leading, .lunar)
    }

    func testVisitorsDecorSeasonsAndHealth() throws {
        var w = World(at: start)
        let g = w.fieldGuide(at: now)
        for key in ["fish", "fruit", "herb", "wood"] { w.estate.grant(key) }
        for action in ["greet", "gift", "invite-" + g.visitor.lowercased(), "buy-lamp", "place-lamp"] {
            try w.perform(action, at: now)
        }
        XCTAssertThrowsError(try w.perform("gift", at: now))
        XCTAssertEqual(w.estate.friends[g.visitor], 3)
        XCTAssertEqual(w.estate.visit(at: now), g.visitor)
        XCTAssertNil(w.estate.visit(at: now.addingTimeInterval(3600)))
        w.act(.move(.sky), at: now)
        try w.perform("place-lamp", at: now)
        XCTAssertEqual(w.estate.decor, ["sky": "lamp"])
        let away = now.addingTimeInterval(48 * 3600)
        XCTAssertEqual(w.fieldGuide(at: away).illness, "dust")
        try w.perform("scan", at: away)
        try w.perform("heal\(1 + Int(w.pet.id.uuid.4)%9)", at: away)
        XCTAssertNil(w.fieldGuide(at: away).illness)
        for day in 3...30 {
            let t = now.addingTimeInterval(Double(day * 86400))
            let guide = w.fieldGuide(at: t)
            XCTAssertEqual(Set(guide.choices.map(\.id)).count, guide.choices.count)
            if guide.weather == "stars" {
                w.estate.grant("pie")
                try w.perform("festival", at: t)
                XCTAssertThrowsError(try w.perform("festival", at: t))
            }
        }
        XCTAssertEqual(w.estate.medals.count, 4)
        XCTAssertLessThanOrEqual(w.estate.log.count, 12)
    }
}

extension WorldTests {
    func testCookingAndReturnChoice() throws {
        var w = World(at: start)
        w.estate.grant("fruit", 12)
        w.estate.grant("moonfruit", 12)
        for n in 1...10 {
            try w.perform("jam", at: now)
            let goals = [
                4: ["stir", "stir", "cool"], 6: ["stoke", "stir", "cool"], 7: ["stir", "stir", "stir"],
                8: ["stoke", "stoke", "cool"], 9: ["stoke", "stir", "stir"], 11: ["stoke", "stir", "stoke"],
            ]
            let goal = try XCTUnwrap(w.fieldGuide(at: now).pattern.first)
            for move in try XCTUnwrap(goals[goal]) { try w.perform(move, at: now) }
            XCTAssertEqual(w.estate.count("jam"), n)
        }
        try w.perform("jam", at: now)
        try w.perform("quit-round", at: now)
        XCTAssertEqual(w.estate.count("fruit"), 2)
        try w.perform("go-grove", at: now)
        let ready = try XCTUnwrap(w.estate.trip?.ready)
        try w.perform("detour", at: ready)
        XCTAssertThrowsError(try w.perform("return", at: ready))
        let t = ready.addingTimeInterval(300)
        XCTAssertThrowsError(try w.perform("detour", at: t))
        try w.perform("return", at: t)
        XCTAssertEqual(w.estate.count("acorn"), 1)
        XCTAssertEqual(w.estate.count("moonseed"), 1)
    }
}
