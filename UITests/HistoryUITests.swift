import XCTest

final class HistoryUITests: XCTestCase {
    @MainActor
    func testSaveFavoriteAndRestore() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        let quantity = app.textFields["input0"]
        XCTAssertTrue(quantity.waitForExistence(timeout: 10))
        quantity.tap(); quantity.typeText("200")
        let percent = app.textFields["input1"]
        percent.tap(); percent.typeText("19")
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        XCTAssertTrue(result.label.contains("38"))
        let save = app.buttons["saveCalculation"]
        if !save.isHittable { app.swipeUp() }
        save.tap()
        app.tabBars.buttons["Historial"].tap()
        let record = app.buttons["historyRecord"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        let favorite = app.buttons["favoriteRecord"]
        XCTAssertTrue(favorite.exists)
        favorite.tap()
        XCTAssertEqual(favorite.label, "Quitar de favoritos")
        record.tap()
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("38"))
        app.tabBars.buttons["Ajustes"].tap()
        XCTAssertTrue(app.navigationBars["Ajustes"].waitForExistence(timeout: 10))
    }
}
