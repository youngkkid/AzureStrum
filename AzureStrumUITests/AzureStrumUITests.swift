import XCTest
final class AzureStrumUITests: XCTestCase {
    func testPracticeJourney() {
        let app = XCUIApplication()
        let name = "UI Groove " + UUID().uuidString.prefix(5)
        app.launch()
        if app.buttons["Continue"].waitForExistence(timeout:5) { app.buttons["Continue"].tap(); app.buttons["Enter the studio"].tap() }
        XCTAssertTrue(app.buttons["Open practice"].waitForExistence(timeout:5))
        app.buttons["Patterns"].tap()
        app.buttons["New pattern"].tap()
        app.buttons["editorSave"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout:3))
        app.alerts.buttons["OK"].tap()
        let field = app.textFields["patternName"]
        field.tap()
        field.typeText(String(name))
        let done = app.buttons["Done typing"]
        XCTAssertTrue(done.waitForExistence(timeout:3))
        if !done.isHittable { app.swipeUp() }
        done.tap()
        app.buttons["editorSave"].tap()
        XCTAssertTrue(app.buttons[String(name)].waitForExistence(timeout:4))
        app.buttons[String(name)].tap()
        XCTAssertTrue(app.buttons["Practice this pattern"].waitForExistence(timeout:4))
        app.buttons["Practice this pattern"].tap()
        app.buttons["Start click"].tap()
        let tap = app.buttons["Tap the beat"]
        XCTAssertTrue(tap.waitForExistence(timeout:3))
        sleep(1); tap.tap(); tap.tap(); tap.tap()
        let save = app.buttons["Save take"]
        if !save.isHittable { app.swipeUp() }
        XCTAssertTrue(save.isEnabled)
        save.tap()
        app.navigationBars.buttons.element(boundBy:0).tap()
        app.buttons["Journal"].tap()
        XCTAssertTrue(app.buttons["Take: " + name].waitForExistence(timeout:5))
        app.terminate(); app.launch()
        XCTAssertTrue(app.buttons["Journal"].waitForExistence(timeout:5))
        app.buttons["Journal"].tap()
        XCTAssertTrue(app.buttons["Take: " + name].waitForExistence(timeout:5))
        app.buttons["Take: " + name].tap()
        XCTAssertTrue(app.staticTexts["TIMING TRACE / LAST 24"].waitForExistence(timeout:4))
        let trace = XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        trace.name = "Final-timing-trace"; trace.lifetime = .keepAlways; add(trace)
        let notes = app.textViews["Session notes"]
        if !notes.isHittable { app.swipeUp() }
        notes.tap(); notes.typeText("Practice review")
        let notesDone = app.buttons["Done typing"]
        if !notesDone.isHittable { app.swipeUp() }
        XCTAssertTrue(notesDone.waitForExistence(timeout:3))
        notesDone.tap()
        app.navigationBars.buttons["Save"].tap()
        app.navigationBars.buttons["Back"].tap()
        app.buttons["Progress"].tap()
        XCTAssertTrue(app.staticTexts["Achievements"].waitForExistence(timeout:4))
    }
}
