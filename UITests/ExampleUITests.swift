import XCTest

final class ExampleUITests: XCTestCase {
    @MainActor
    func testPreviewAndLoadDoNotRecordHistory() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        let first = app.textFields["input0"]
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        first.tap(); first.typeText("20")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }
        app.buttons["showExample"].tap()
        XCTAssertTrue(app.staticTexts["exampleResult"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["exampleResult"].label, "47,5")
        app.buttons["closeExample"].tap()
        XCTAssertEqual(first.value as? String, "20")
        app.buttons["calculationMode"].tap()
        let ratio = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Qué porcentaje representa")).firstMatch
        XCTAssertTrue(ratio.waitForExistence(timeout: 10))
        ratio.tap()
        app.buttons["showExample"].tap()
        let result = app.staticTexts["exampleResult"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        XCTAssertEqual(result.label, "90%")
        XCTAssertEqual(app.staticTexts["exampleOperation"].label, "90.000 ÷ 100.000 × 100 = 90%")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "porcentajes-ejemplo"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let use = app.buttons["loadExample"]
        if !use.isHittable { app.swipeUp() }
        use.tap()
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("90%"))
        XCTAssertEqual(first.value as? String, "100000")
        XCTAssertEqual(app.textFields["input1"].value as? String, "90000")
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(app.staticTexts["Sin cálculos guardados"].waitForExistence(timeout: 10))
    }
}
