import XCTest

final class CorrectionUITests: XCTestCase {
    @MainActor
    private func launch(largeText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-numberStyle", "chilean", "-decimalPlaces", "2", "-historyEnabled", "YES"]
        if largeText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launch()
        return app
    }

    @MainActor
    func testAmbiguousReadingAndUndo() {
        let app = launch()
        let percentage = app.textFields["input1"]
        XCTAssertTrue(percentage.waitForExistence(timeout: 10))
        percentage.tap()
        percentage.typeText("100")
        let amount = app.textFields["input0"]
        amount.tap()
        amount.typeText("0.125")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }
        let alternative = app.buttons["confirmAlternativeInput0"]
        let current = app.buttons["confirmCurrentInput0"]
        XCTAssertTrue(alternative.waitForExistence(timeout: 5))
        XCTAssertTrue(current.exists)
        XCTAssertTrue(alternative.label.contains("0,125"))
        XCTAssertTrue(current.label.contains("125"))
        XCTAssertTrue(app.buttons["copyResult"].exists)
        XCTAssertFalse(app.buttons["copyResult"].isEnabled)
        XCTAssertTrue(app.buttons["saveCalculation"].exists)
        XCTAssertFalse(app.buttons["saveCalculation"].isEnabled)
        for _ in 0..<4 where !alternative.isHittable { app.swipeUp() }
        alternative.tap()
        XCTAssertEqual(amount.value as? String, "0,125")
        XCTAssertFalse(app.buttons["confirmAlternativeInput0"].exists)
        XCTAssertTrue(app.buttons["copyResult"].isEnabled)
        XCTAssertTrue(app.buttons["saveCalculation"].isEnabled)
        XCTAssertTrue(app.buttons["copyFullResult"].waitForExistence(timeout: 5))
        let clear = app.buttons["clearCalculation"]
        for _ in 0..<4 where !clear.isHittable { app.swipeUp() }
        clear.tap()
        let undo = app.buttons["Deshacer limpieza"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertEqual(amount.value as? String, "0,125")
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("0,13"))
    }

    @MainActor
    func testLargeTextExampleCalculation() {
        let app = launch(largeText: true)
        let heading = app.buttons["exampleHeading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 10))
        for _ in 0..<8 where !heading.isHittable { app.swipeUp() }
        heading.tap()
        let load = app.buttons["loadExample"]
        for _ in 0..<12 where !load.isHittable { app.swipeUp() }
        load.tap()
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(result.label.contains("47,5"))
        for _ in 0..<8 where !result.isHittable { app.swipeUp() }
        XCTAssertTrue(result.isHittable)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "resultado-texto-accesible"
        capture.lifetime = .keepAlways
        add(capture)
    }
}
