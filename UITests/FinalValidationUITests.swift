import XCTest

final class FinalValidationUITests: XCTestCase {
    @MainActor
    func testRotationKeepsResult() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        calculate38(app)
        XCTAssertTrue(waitForOrientation(app, landscape: false))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForOrientation(app, landscape: true), "La interfaz debe rotar a horizontal")
        assert38(app)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForOrientation(app, landscape: false), "La interfaz debe volver a vertical")
        assert38(app)
    }


    @MainActor
    func testRotationKeepsActiveInput() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-numberStyle", "chilean", "-decimalPlaces", "2"]
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        let percent = app.textFields["input1"]
        XCTAssertTrue(percent.waitForExistence(timeout: 10))
        percent.tap()
        percent.typeText("19")
        let amount = app.textFields["input0"]
        amount.tap()
        amount.typeText("200")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForOrientation(app, landscape: true))
        XCTAssertEqual(percent.value as? String, "19")
        XCTAssertEqual(amount.value as? String, "200")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }
        assert38(app)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForOrientation(app, landscape: false))
        assert38(app)
    }

    @MainActor
    func testPersistentHistoryAndAppearance() {
        // Default launch uses the actual on-disk store.
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Historial"].tap()
        clearHistory(app)
        app.tabBars.buttons["Calcular"].tap()
        calculate38(app)
        let copy = app.buttons["copyResult"]
        if !copy.isHittable { app.swipeUp() }
        XCTAssertTrue(copy.isHittable)
        copy.tap()
        XCTAssertTrue(copy.label.contains("Copiado"))
        app.tabBars.buttons["Historial"].tap()
        let record = app.buttons["historyRecord"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        XCTAssertTrue(record.label.contains("38"))
        let favorite = app.buttons["favoriteRecord"]
        XCTAssertTrue(favorite.waitForExistence(timeout: 10))
        XCTAssertTrue(waitForFavorite(favorite, label: "Marcar favorito"))
        let beforeFavorite = XCTAttachment(screenshot: app.screenshot())
        beforeFavorite.name = "favorito-antes-del-toque"
        beforeFavorite.lifetime = .keepAlways
        add(beforeFavorite)
        favorite.tap()
        XCTAssertTrue(waitForFavorite(favorite, label: "Quitar de favoritos"),
                      "El botón debe activar el favorito antes de salir del historial")
        app.tabBars.buttons["Ajustes"].tap()
        selectAppearance("Oscura", app: app)
        app.tabBars.buttons["Calcular"].tap()
        assert38(app)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "porcentajes-oscuro"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.terminate()
        app.launch()
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        XCTAssertTrue(record.label.contains("38"))
        XCTAssertTrue(waitForFavorite(favorite, label: "Quitar de favoritos"),
                      "El favorito debe conservarse después de cerrar y abrir la aplicación")
        record.tap()
        assert38(app)
        app.tabBars.buttons["Ajustes"].tap()
        let picker = app.buttons["appearancePicker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        XCTAssertTrue(appearance(picker).contains("Oscura"))
        selectAppearance("Automática", app: app)
        app.tabBars.buttons["Historial"].tap()
        clearHistory(app)
    }

    @MainActor
    private func waitForFavorite(_ button: XCUIElement, label: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true AND enabled == true AND label == %@", label),
            object: button)
        return XCTWaiter.wait(for: [expectation], timeout: 10) == .completed
    }

    @MainActor
    private func calculate38(_ app: XCUIApplication) {
        let percent = app.textFields["input1"]
        XCTAssertTrue(percent.waitForExistence(timeout: 10))
        percent.tap(); percent.typeText("19")
        let quantity = app.textFields["input0"]
        quantity.tap(); quantity.typeText("200")
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        assert38(app)
    }

    @MainActor
    private func assert38(_ app: XCUIApplication) {
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        XCTAssertTrue(result.label.contains("38"))
    }

    @MainActor
    private func waitForOrientation(_ app: XCUIApplication, landscape: Bool) -> Bool {
        let limit = Date().addingTimeInterval(10)
        while Date() < limit {
            let frame = app.frame
            if frame.width > 0 && frame.height > 0 && (frame.width > frame.height) == landscape { return true }
            Thread.sleep(forTimeInterval: 0.2)
        }
        return false
    }

    @MainActor
    private func appearance(_ picker: XCUIElement) -> String {
        "\(picker.label) \(picker.value ?? "")"
    }

    @MainActor
    private func selectAppearance(_ name: String, app: XCUIApplication) {
        let picker = app.buttons["appearancePicker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        picker.tap()
        let option = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 10))
        option.tap()
        XCTAssertTrue(appearance(picker).contains(name))
    }

    @MainActor
    private func clearHistory(_ app: XCUIApplication) {
        let clear = app.buttons["clearHistory"]
        XCTAssertTrue(clear.waitForExistence(timeout: 10))
        if clear.isEnabled {
            clear.tap()
            app.buttons["Eliminar todos"].tap()
            XCTAssertTrue(app.staticTexts["Sin cálculos guardados"].waitForExistence(timeout: 10))
        }
    }
}
