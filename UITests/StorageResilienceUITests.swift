import XCTest

final class StorageResilienceUITests: XCTestCase {
    @MainActor
    func testPersistentFailureLeavesCalculatorUsable() {
        let app = launch("--ui-testing-storage-failure")
        calculate38(app)
        XCTAssertFalse(app.buttons["saveCalculation"].exists)
        XCTAssertTrue(app.buttons["copyResult"].exists)
        XCTAssertTrue(app.buttons["copyResult"].isEnabled)
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "El almacenamiento local no está disponible")).firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["clearHistory"].isEnabled)
    }

    @MainActor
    func testTotalFailureExposesEmergencyCalculator() {
        let app = launch("--ui-testing-no-storage")
        XCTAssertTrue(app.staticTexts["Historial local no disponible"].waitForExistence(timeout: 10))
        calculate38(app)
        XCTAssertFalse(app.tabBars.buttons["Historial"].exists)
        XCTAssertFalse(app.buttons["saveCalculation"].exists)
        XCTAssertTrue(app.buttons["copyResult"].isEnabled)
    }

    @MainActor
    private func launch(_ fault: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", fault, "-numberStyle", "chilean", "-decimalPlaces", "2", "-historyEnabled", "YES"]
        app.launch()
        return app
    }

    @MainActor
    private func calculate38(_ app: XCUIApplication) {
        let percent = app.textFields["input1"]
        XCTAssertTrue(percent.waitForExistence(timeout: 10))
        percent.tap()
        percent.typeText("19")
        let amount = app.textFields["input0"]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        amount.tap()
        amount.typeText("200")
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        XCTAssertTrue(result.label.hasPrefix("Resultado: 38"))
    }
}
