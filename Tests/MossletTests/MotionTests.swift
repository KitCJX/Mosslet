import SwiftUI
import XCTest

@testable import Mosslet
@testable import PetLife

final class MotionTests: XCTestCase {
    func testRestAndExcursions() {
        var frame = MotionFrame()
        var furthest = Set<CGFloat>()
        for _ in 0..<80 {
            frame.advance(sleeping: false, egg: false)
            if abs(frame.stride) == 16 { furthest.insert(frame.stride) }
        }
        XCTAssertEqual(furthest, [-16, 16])
        for (sleeping, egg) in [(true, false), (false, true)] {
            var rest = MotionFrame()
            for _ in 0..<60 {
                rest.advance(sleeping: sleeping, egg: egg)
                XCTAssertEqual(rest.clip, .idle)
            }
        }
        for clip in [
            GestureClip.play, .walk(-1), .eat("leaf"), .clean, .blink, .tend("water"), .grow(0),
            .game("reel", won: true), .party(.christmas, preview: false),
        ] {
            var action = MotionFrame(clip: clip)
            for i in 0..<clip.length {
                XCTAssertEqual(action.index, i)
                if clip == .grow(0) { XCTAssertEqual(action.previousKind, i < 8 ? 0 : nil) }
                action.advance(sleeping: false, egg: false)
            }
            XCTAssertEqual(action.clip, .idle)
            XCTAssertEqual(action.stride, 0)
        }
    }

    @MainActor
    func testHidingAndReducedMotionCancelClips() async {
        let motion = SceneMotion()
        for (visible, reduced) in [(false, false), (true, true)] {
            motion.update(visible: true, reduced: false, night: false, egg: false)
            motion.play(.play)
            XCTAssertEqual(motion.frame.clip, .play)
            motion.update(visible: visible, reduced: reduced, night: false, egg: false)
            motion.play(.party(.easter, preview: true))
            XCTAssertFalse(motion.enabled)
            try? await Task.sleep(nanoseconds: 180_000_000)
            XCTAssertEqual(motion.frame, MotionFrame())
        }
    }

    @MainActor
    func testBookAloneAndSharedSave() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let defaults = UserDefaults.standard
        let prior = defaults.string(forKey: "lastSeenForm")
        defer {
            defaults.set(prior, forKey: "lastSeenForm")
            try? FileManager.default.removeItem(at: dir)
        }
        let service = GameService(directory: dir)
        let w = try service.read(at: Date().addingTimeInterval(-200))
        defaults.set(w.pet.id.uuidString + "/0", forKey: "lastSeenForm")
        let garden = try Garden(service: service)
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        garden.visibility(home: false, book: true)
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : .grow(0))
        garden.care(.play)
        let reaction = garden.festivals.found.first.map { GestureClip.party($0, preview: false) } ?? .play
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : reaction)
        garden.visibility(home: true, book: true)
        garden.visibility(home: false, book: true)
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : reaction)
        let previous = garden.festivals.found
        let external = try service.perform(.care(.feed(.leaf)))
        for _ in 0..<80 where garden.world != external {
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        XCTAssertEqual(garden.world, external)
        let surprise = garden.festivals.found.first { !previous.contains($0) }
        let reply = surprise.map { GestureClip.party($0, preview: false) } ?? .eat("leaf")
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : reply)
        garden.visibility(home: false, book: false)
        XCTAssertFalse(garden.motion.enabled)
        garden.visibility(home: true, book: false)
        XCTAssertEqual(garden.motion.frame.clip, .idle)
        XCTAssertEqual(try service.read(), external)

        let valentine = Calendar(identifier: .gregorian).date(
            from: DateComponents(year: 2098, month: 2, day: 14, hour: 12))!
        let festival = try service.perform(.care(.feed(.berry)), at: valentine)
        for _ in 0..<80 where garden.world != festival {
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        XCTAssertEqual(garden.world, festival)
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : .party(.valentine, preview: false))
        garden.care(.feed(.berry))
        XCTAssertEqual(garden.motion.frame.clip, reduced ? .idle : .eat("berry"))
        garden.visibility(home: false, book: false)
    }

    func testEchoStartsAtFirstNoteAndSeparatesRepeats() {
        for i in 0..<24 {
            let f = MotionFrame(beat: 17, clip: .game("train", won: false), index: i)
            let pattern = [1, 1, 3, 2, 3, 1]
            XCTAssertEqual(f.echoNote(pattern), i % 4 == 3 ? nil : pattern[i / 4])
            XCTAssertNil(f.echoNote([]))
        }
        XCTAssertNil(MotionFrame(clip: .game("hide", won: false)).echoNote([1, 2, 3]))
    }

    func testSavedActionsDriveReactions() throws {
        let now = Date()
        var w = World(at: now.addingTimeInterval(-500))
        let before = w
        w.act(.feed(.leaf), at: now)
        XCTAssertEqual(GestureClip.activity(from: before, to: w), .eat("leaf"))
        try w.perform("train", at: now)
        let pattern = w.fieldGuide(at: now).pattern
        try w.perform("hide", at: now)
        XCTAssertTrue(w.fieldGuide(at: now).pattern.isEmpty)
        for (i, note) in pattern.enumerated() {
            let old = w
            try w.perform("note\(note)", at: now)
            let reaction = GestureClip.activity(from: old, to: w)
            XCTAssertEqual(reaction, .game("note\(note)", won: i == pattern.count - 1))
            XCTAssertEqual(MotionFrame(clip: reaction).game, "train")
        }
        for (move, name) in [("dig4", "dig"), ("reel", "fish"), ("cool", "jam")] {
            XCTAssertEqual(MotionFrame(clip: .game(move, won: false)).game, name)
        }
    }

    @MainActor
    func testBothHouseSizesAndAllRoundsDrawDifferentFrames() async throws {
        let now = Date()
        let world = World(at: now.addingTimeInterval(-500))
        let pet = world.pet.observed(at: now)
        let motion = SceneMotion()
        func pixels(_ view: some View, frame: MotionFrame) throws -> Data {
            motion.frame = frame
            let renderer = ImageRenderer(content: view)
            let image = try XCTUnwrap(renderer.cgImage)
            return try XCTUnwrap(image.dataProvider?.data) as Data
        }
        for width: CGFloat in [270, 566] {
            let home = Landscape(pet: pet, estate: world.estate, now: now, motion: motion)
                .frame(width: width, height: width * 106 / 240)
            let still = try pixels(home, frame: MotionFrame())
            var pictures = Set<Data>()
            for event in Occasion.allCases {
                let view = Landscape(pet: pet, estate: world.estate, now: now, motion: motion, preview: event)
                    .frame(width: width, height: width * 106 / 240)
                let frame = MotionFrame(clip: .party(event, preview: true), index: 3)
                let preview = try pixels(view, frame: frame)
                XCTAssertNotEqual(try pixels(view, frame: MotionFrame()), preview)
                XCTAssertEqual(frame.displayed(), MotionFrame())
                XCTAssertEqual(try pixels(home, frame: frame), try pixels(home, frame: MotionFrame()))
                XCTAssertTrue(pictures.insert(preview).inserted)
            }
            for clip in [GestureClip.play, .eat("berry"), .clean, .walk(1), .grow(0)] {
                XCTAssertNotEqual(try pixels(home, frame: MotionFrame(clip: clip, index: 3)), still)
            }
        }
        for (game, move) in [("fish", "reel"), ("dig", "dig1"), ("train", "note2"), ("jam", "stir")] {
            var round = world
            round.estate.grant("fruit")
            round.estate.grant("moonfruit")
            try round.perform(game, at: now)
            let scene = GameScene(guide: round.fieldGuide(at: now), pet: pet, now: now, motion: motion)
                .frame(width: 400, height: 116)
            let first = try pixels(scene, frame: MotionFrame())
            let next = try pixels(scene, frame: MotionFrame(beat: 1, clip: .game(move, won: false), index: 3))
            XCTAssertNotEqual(first, next)
        }
    }
}
