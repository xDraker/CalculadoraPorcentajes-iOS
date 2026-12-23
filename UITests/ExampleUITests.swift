import XCTest

final class ExampleUITests: XCTestCase {
    @MainActor
    func testInlineExampleAndLiveRepresentationDoNotRecordHistory() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        let first = app.textFields["input0"]
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["showExample"].exists)
        first.tap(); first.typeText("20")
        if app.buttons["closeKeyboard"].exists { app.buttons["closeKeyboard"].tap() }
        let heading = app.staticTexts["exampleHeading"]
        scrollTo(heading, app: app)
        XCTAssertTrue(heading.exists)
        XCTAssertEqual(app.staticTexts["exampleResult"].label, "47,5")
        for _ in 0..<3 where !first.isHittable { app.swipeDown() }
        XCTAssertEqual(first.value as? String, "20")
        app.buttons["calculationMode"].tap()
        let ratio = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Qué porcentaje representa")).firstMatch
        XCTAssertTrue(ratio.waitForExistence(timeout: 10))
        ratio.tap()
        let result = app.staticTexts["exampleResult"]
        scrollTo(result, app: app)
        XCTAssertEqual(result.label, "90%")
        XCTAssertEqual(app.staticTexts["exampleOperation"].label, "90.000 ÷ 100.000 × 100 = 90%")
        let representation = app.descendants(matching: .any).matching(identifier: "exampleRepresentation").firstMatch
        scrollTo(representation, app: app)
        XCTAssertTrue((representation.value as? String ?? "").contains("90% de la referencia"))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "porcentajes-ejemplo-directo"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let use = app.buttons["loadExample"]
        scrollTo(use, app: app)
        use.tap()
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("90%"))
        XCTAssertEqual(first.value as? String, "100000")
        XCTAssertEqual(app.textFields["input1"].value as? String, "90000")
        let live = app.descendants(matching: .any).matching(identifier: "liveRepresentation").firstMatch
        scrollTo(live, app: app)
        XCTAssertTrue((live.value as? String ?? "").contains("90% de la referencia"))
        let chart = XCTAttachment(screenshot: app.screenshot())
        chart.name = "porcentajes-representacion-real"
        chart.lifetime = .keepAlways
        add(chart)
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(app.staticTexts["Sin cálculos guardados"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, app: XCUIApplication) {
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "No se encontró el elemento visible")
    }
}
