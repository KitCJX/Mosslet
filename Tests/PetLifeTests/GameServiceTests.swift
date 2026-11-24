import Foundation
import XCTest

@testable import PetLife

final class GameServiceTests: XCTestCase {
    func testSharedSaveAndStaleWindowAfterBreeding() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let gui = GameService(directory: dir)
        let terminal = GameService(directory: dir)
        let birth = Date()
        let adult = birth.addingTimeInterval(Pet.adultAge)
        let first = try terminal.read(at: birth)
        XCTAssertThrowsError(try gui.perform(.care(.feed(.berry)), at: birth))
        try terminal.perform(.care(.move(.water)), at: birth)
        try gui.perform(.care(.play), for: first.pet.id, at: adult)
        XCTAssertEqual(try terminal.read().pet.habitat, .water)
        XCTAssertEqual(try terminal.read().pet.playCount, 1)
        let child = try terminal.perform(.breed(first.partners[0].id), at: adult)
        XCTAssertThrowsError(try gui.perform(.care(.clean), for: first.pet.id, at: adult)) {
            XCTAssertEqual($0 as? GameConflict, .petChanged)
        }
        XCTAssertEqual(try gui.read(), child)
        XCTAssertEqual(child.pet.cleanCount, 0)
    }
}
