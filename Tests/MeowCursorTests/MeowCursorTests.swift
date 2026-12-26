import XCTest
@testable import MeowCursorCore

final class MeowCursorTests: XCTestCase {
    func testLoadAllCharactersAndDittoFaces() throws {
        let cast = try Body.loadCast()
        XCTAssertEqual(cast.count, CharacterInfo.all.count)
        for ch in CharacterInfo.all {
            let body = try XCTUnwrap(cast[ch.id], "Missing body for \(ch.id)")
            XCTAssertGreaterThan(body.bones.count, 0)
            XCTAssertGreaterThan(body.verts.count, 0)
            XCTAssertGreaterThan(body.tris.count, 0)
            XCTAssertNotNil(body.clips["idle"], "\(ch.id) missing idle clip")
            XCTAssertNotNil(body.clips["walk"], "\(ch.id) missing walk clip")
            XCTAssertNotNil(body.clips["run"], "\(ch.id) missing run clip")
            if ch.id != "ditto" && body.head >= 0 {
                let face = body.buildDittoFaceMesh()
                XCTAssertNotNil(face)
                XCTAssertGreaterThan(face?.tris.count ?? 0, 0)
            }
        }
    }

    func testVoiceBinLoads() throws {
        let voice = try Voice()
        XCTAssertTrue(voice.names.contains("meow"))
        XCTAssertTrue(voice.names.contains("purr"))
    }

    func testSettingsRoundTrip() {
        var s = AppSettings()
        s.enabled = false
        s.size = 132
        s.volume = 75
        s.character = "ditto"
        s.dittoForms = ["cat", "rowlet"]
        s.coat.pattern = .calico
        s.coat.base = 0x112233
        s.coat.white = true

        let parsed = AppSettings.parse(s.serialize())
        XCTAssertEqual(parsed.enabled, false)
        XCTAssertEqual(parsed.size, 132)
        XCTAssertEqual(parsed.volume, 75)
        XCTAssertEqual(parsed.character, "ditto")
        XCTAssertEqual(parsed.dittoForms, ["cat", "rowlet"])
        XCTAssertEqual(parsed.coat.pattern, .calico)
        XCTAssertEqual(parsed.coat.base, 0x112233)
        XCTAssertEqual(parsed.coat.white, true)
    }

    func testBrainAndMotionSimulation() throws {
        let cast = try Body.loadCast()
        let cat = try XCTUnwrap(cast["cat"])
        let brain = Brain(clips: cat.clips, seed: 42)
        let motion = Motion(body: cat)

        var senses = Senses()
        senses.left = 0; senses.top = 0; senses.right = 1440; senses.bottom = 900
        senses.x = 400; senses.y = 400

        for i in 0..<600 {
            if i == 100 { senses.x = 900; senses.y = 500 }
            if i == 250 { brain.ask("Yarn") }
            if i == 400 { brain.ask("meow") }
            brain.step(delta: 1.0 / 60.0, senses: senses)
            motion.step(dt: 1.0 / 60.0, brain: brain, u: 88.0 / Body.standing)
            XCTAssertFalse(brain.x.isNaN)
            XCTAssertFalse(brain.y.isNaN)
            XCTAssertFalse(motion.angle.isNaN)
        }
    }
}
