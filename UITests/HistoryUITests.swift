import XCTest

final class HistoryUITests: XCTestCase {
    @MainActor
    func testSaveFavoriteAndRestore() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        let percent = app.textFields["input1"]
        XCTAssertTrue(percent.waitForExistence(timeout: 10))
        percent.tap(); percent.typeText("19")
        let quantity = app.textFields["input0"]
        quantity.tap(); quantity.typeText("200")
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
        XCTAssertTrue(record.label.contains("19% de 200"))
        let favorite = app.buttons["favoriteRecord"]
        XCTAssertTrue(favorite.exists)
        favorite.tap()
        XCTAssertEqual(favorite.label, "Quitar de favoritos")
        capture(app, name: "porcentajes-historial")
        record.tap()
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("38"))
        app.tabBars.buttons["Ajustes"].tap()
        XCTAssertTrue(app.navigationBars["Ajustes"].waitForExistence(timeout: 10))
        capture(app, name: "porcentajes-ajustes")
    }

    @MainActor
    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
