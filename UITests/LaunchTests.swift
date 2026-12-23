import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testLaunchShowsSpanishCalculator() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Porcentajes"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["calculationMode"].exists)
        XCTAssertTrue(app.textFields["input0"].exists)
        XCTAssertTrue(app.textFields["input1"].exists)
    }

    @MainActor
    func testLiveCoverageWithSeparateComplement() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["calculationMode"].tap()
        let ratio = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Qué porcentaje representa")).firstMatch
        XCTAssertTrue(ratio.waitForExistence(timeout: 10))
        ratio.tap()
        let total = app.textFields["input0"]
        total.tap()
        total.typeText("100000")
        let partial = app.textFields["input1"]
        partial.tap()
        partial.typeText("90000")
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        XCTAssertTrue(result.label.contains("90%"))
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        let remaining = app.descendants(matching: .any).matching(identifier: "detail-value-0").firstMatch
        let percentage = app.descendants(matching: .any).matching(identifier: "detail-value-1").firstMatch
        XCTAssertTrue(remaining.waitForExistence(timeout: 10))
        XCTAssertEqual(remaining.label, "Restante")
        XCTAssertEqual(remaining.value as? String, "10.000")
        XCTAssertEqual(percentage.label, "Porcentaje restante")
        XCTAssertEqual(percentage.value as? String, "10%")
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "porcentajes-calcular"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
