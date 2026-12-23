import XCTest
@testable import AzureStrum
final class RhythmTests: XCTestCase {
    func testTiming() {
        XCTAssertEqual(RhythmMath.offset(elapsed:0.47,bpm:120),-30,accuracy:0.00001)
        XCTAssertEqual(RhythmMath.offset(elapsed:0.52,bpm:120),20,accuracy:0.00001)
        XCTAssertEqual(RhythmMath.meanAbsolute([-30,20]),25)
        XCTAssertNil(RhythmMath.meanAbsolute([]))
        XCTAssertEqual(RhythmMath.beats(elapsed:1.51,bpm:120,meter:3),0)
    }
    func testTraceScaleUsesSharedZero() {
        XCTAssertEqual(RhythmMath.traceHeight(0),0)
        XCTAssertEqual(RhythmMath.traceHeight(100),20)
        XCTAssertEqual(RhythmMath.traceCenter(100),-10)
        XCTAssertEqual(RhythmMath.traceCenter(-100),10)
        XCTAssertEqual(RhythmMath.traceHeight(500),40)
        XCTAssertEqual(RhythmMath.traceCenter(-500),20)
    }
    func testPatternValidationAndResize() {
        var p = Pattern(name:"  ",bpm:100,meter:4,strokes:[.down,.up,.rest,.down])
        XCTAssertNotNil(p.error)
        p.name = "Verse"; p.changeMeter(6)
        XCTAssertEqual(p.strokes,[.down,.up,.rest,.down,.down,.down])
        XCTAssertNil(p.error)
        p.changeMeter(2)
        XCTAssertEqual(p.strokes,[.down,.up])
        p.bpm = 221; XCTAssertNotNil(p.error)
    }
    func testPersistenceAndBadges() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:base) }
        let storage = LocalStorage(url:base.appendingPathComponent("data.json"))
        XCTAssertEqual(try storage.load(), Ledger())
        var ledger = Ledger(patterns:[.free(bpm:120,meter:4)])
        ledger.sessions = [.init(date:Date(),pattern:"Free practice",bpm:120,meter:4,seconds:65,offsets:Array(repeating:20,count:8))]
        ledger.refreshAchievements()
        XCTAssertEqual(ledger.unlocked,[.first,.pocket,.long])
        try storage.save(ledger)
        XCTAssertEqual(try storage.load(),ledger)
        ledger.sessions.removeAll(); ledger.refreshAchievements()
        XCTAssertEqual(ledger.unlocked,[.first,.pocket,.long])
    }
    @MainActor func testAudioWAV() {
        let wave = PracticeClock.clickWave(bpm:120,meter:4)
        XCTAssertEqual(String(data:wave.prefix(4),encoding:.ascii),"RIFF")
        XCTAssertEqual(wave.count,44+88200*2)
        XCTAssertTrue(wave.dropFirst(44).contains { $0 != 0 })
    }
}
