import XCTest

@testable import PetLife

final class FestivalTests: XCTestCase {
    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    func testCalendarAndClues() {
        let fixtures: [(Occasion, Date)] = [
            (.newYear, date(2027, 1, 1)), (.children, date(2027, 1, 9)), (.lunar, date(2027, 2, 6)),
            (.valentine, date(2027, 2, 14)), (.pi, date(2027, 3, 14)), (.easter, date(2027, 3, 28)),
            (.songkran, date(2027, 4, 14)), (.earth, date(2027, 4, 22)), (.ocean, date(2027, 6, 8)),
            (.stars, date(2027, 7, 7)), (.cat, date(2027, 8, 8)), (.moon, date(2026, 9, 25)),
            (.halloween, date(2027, 10, 31)), (.mosslet, date(2027, 11, 24)), (.christmas, date(2027, 12, 25)),
            (.anniversary, date(2027, 5, 10)),
        ]
        XCTAssertEqual(Set(fixtures.map(\.0)), Set(Occasion.allCases))
        for (event, now) in fixtures {
            var w = World(at: date(2026, 5, 10))
            let first = w.fieldGuide(at: now)
            XCTAssertEqual(first.festivals.active, [event])
            XCTAssertEqual(first.festivals.outfit, event)
            XCTAssertTrue(first.activities[0].description.contains(event.secret.clue))
            if let place = event.secret.place {
                w.act(.move(place == .sky ? .water : .sky), at: now)
                w.act(event.secret.action, at: now)
                XCTAssertTrue(w.festivals(at: now).unlocked.isEmpty)
                w.act(.move(place), at: now)
            }
            w.act(event.secret.action, at: now)
            let log = w.estate.log
            w.act(event.secret.action, at: now)
            XCTAssertEqual(w.estate.log, log)
            XCTAssertEqual(w.festivals(at: now).found, [event])
            XCTAssertEqual(w.estate.items, first.inventory)
            XCTAssertEqual(w.estate.coins, first.coins)
        }
    }

    func testSongkranAtLocalMidnightAndEasterOverlap() {
        let bangkok = TimeZone(identifier: "Asia/Bangkok")!
        let midnight = ISO8601DateFormatter().date(from: "2031-04-12T17:00:00Z")!
        let w = World(at: midnight.addingTimeInterval(-3600))
        XCTAssertTrue(w.festivals(at: midnight.addingTimeInterval(-1), zone: bangkok).active.isEmpty)
        XCTAssertTrue(w.festivals(at: midnight, zone: .gmt).active.isEmpty)
        XCTAssertEqual(w.festivals(at: midnight, zone: bangkok).active, [.songkran, .easter])
        XCTAssertEqual(w.festivals(at: midnight.addingTimeInterval(3 * 86400 - 1), zone: bangkok).active, [.songkran])
        XCTAssertTrue(w.festivals(at: midnight.addingTimeInterval(3 * 86400), zone: bangkok).active.isEmpty)
        var both = World(at: date(2031, 4, 12))
        both.act(.feed(.leaf), at: date(2031, 4, 13))
        both.act(.clean, at: date(2031, 4, 13))
        XCTAssertEqual(both.festivals(at: date(2031, 4, 13)).found, [.songkran, .easter])
    }

    func testYearBoundaryAndAnniversaryAfterBreeding() {
        let eve = date(2024, 12, 31)
        var w = World(at: date(2024, 2, 29))
        w.act(.move(.sky), at: eve)
        w.act(.play, at: eve)
        XCTAssertEqual(w.festivals(at: date(2025, 1, 1)).found, [.newYear])
        XCTAssertTrue(w.breed(with: w.partners[0].id, at: eve))
        XCTAssertEqual(w.festivals(at: date(2025, 2, 28)).active, [.anniversary])
        XCTAssertTrue(w.festivals(at: date(2025, 12, 31)).found.isEmpty)
        XCTAssertTrue(w.festivals(at: date(2028, 2, 28)).active.isEmpty)
        XCTAssertEqual(w.festivals(at: date(2028, 2, 29)).active, [.anniversary])
    }

    func testKeepsakesSurviveRelaunchAndNewEgg() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let service = GameService(directory: dir)
        let now = date(2027, 4, 13)
        let egg = try service.perform(.care(.clean), at: now)
        XCTAssertTrue(egg.festivals(at: now).unlocked.isEmpty)
        XCTAssertThrowsError(try service.perform(.explore("wear-songkran"), at: now))
        let later = now.addingTimeInterval(120)
        try service.perform(.care(.clean), at: later)
        try service.perform(.explore("wear-songkran"), at: later)
        let adult = date(2027, 4, 20)
        try service.perform(.breed(egg.partners[0].id), at: adult)
        let saved = try GameService(directory: dir).read(at: adult)
        XCTAssertEqual(saved.generation, 2)
        XCTAssertEqual(saved.festivals(at: adult).outfit, .songkran)
        let christmas = date(2027, 12, 24)
        XCTAssertEqual(saved.festivals(at: christmas).outfit, .songkran)
        XCTAssertEqual(saved.festivals(at: christmas).scene, .christmas)
        let reset = try service.perform(.explore("wear-auto"), at: christmas)
        XCTAssertEqual(reset.festivals(at: christmas).outfit, .christmas)
        XCTAssertNil(reset.festivals(at: date(2027, 12, 26)).outfit)
    }
}
