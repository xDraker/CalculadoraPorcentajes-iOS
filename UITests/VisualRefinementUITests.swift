import XCTest

final class VisualRefinementUITests: XCTestCase {
    @MainActor
    func testExampleDoesNotReplaceDraftWithoutConfirmation() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-numberStyle", "chilean", "-decimalPlaces", "2"]
        app.launch()

        let amount = app.textFields["input0"]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        amount.tap()
        amount.typeText("12")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }

        let heading = app.buttons["exampleHeading"]
        reveal(heading, app: app)
        heading.tap()
        let use = app.buttons["loadExample"]
        reveal(use, app: app)
        use.tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        let cancel = alert.buttons["Cancelar"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertEqual(amount.value as? String, "12")

        reveal(use, app: app)
        use.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        let replace = alert.buttons["Reemplazar valores"]
        XCTAssertTrue(replace.waitForExistence(timeout: 5))
        replace.tap()
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("47,5"))
        XCTAssertEqual(amount.value as? String, "250")
    }

    @MainActor
    func testDiscountAboveOneHundredExplainsNegativePrice() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-numberStyle", "chilean", "-decimalPlaces", "2"]
        app.launch()

        let menu = app.buttons["calculationMode"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        let discount = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Descuento")).firstMatch
        XCTAssertTrue(discount.waitForExistence(timeout: 5))
        discount.tap()
        let amount = app.textFields["input0"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.tap()
        amount.typeText("100")
        let percentage = app.textFields["input1"]
        percentage.tap()
        percentage.typeText("125")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }

        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(result.label.contains("-25"))
        let note = app.staticTexts["calculationInterpretation"]
        reveal(note, app: app)
        XCTAssertTrue(note.label.contains("precio final negativo"))
    }

    @MainActor
    private func reveal(_ element: XCUIElement, app: XCUIApplication) {
        for _ in 0..<12 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable)
    }
}
