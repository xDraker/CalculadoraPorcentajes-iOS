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
        let heading = app.buttons["exampleHeading"]
        scrollTo(heading, app: app)
        XCTAssertEqual(heading.value as? String, "Contraído")
        XCTAssertFalse(app.staticTexts["exampleResult"].exists)
        XCTAssertFalse(app.buttons["loadExample"].exists)
        let collapsed = XCTAttachment(screenshot: app.screenshot())
        collapsed.name = "ejemplo-contraido"
        collapsed.lifetime = .keepAlways
        add(collapsed)
        heading.tap()
        XCTAssertEqual(heading.value as? String, "Desplegado")
        XCTAssertTrue(app.staticTexts["exampleResult"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["exampleResult"].label, "47,5")
        heading.tap()
        XCTAssertEqual(heading.value as? String, "Contraído")
        XCTAssertFalse(app.staticTexts["exampleResult"].exists)
        XCTAssertFalse(app.buttons["loadExample"].exists)
        for _ in 0..<3 where !first.isHittable { app.swipeDown() }
        XCTAssertEqual(first.value as? String, "20")
        app.buttons["calculationMode"].tap()
        let ratio = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Qué porcentaje representa")).firstMatch
        XCTAssertTrue(ratio.waitForExistence(timeout: 10))
        ratio.tap()
        scrollTo(heading, app: app)
        XCTAssertEqual(heading.value as? String, "Contraído")
        heading.tap()
        XCTAssertEqual(heading.value as? String, "Desplegado")
        let expanded = XCTAttachment(screenshot: app.screenshot())
        expanded.name = "ejemplo-desplegado"
        expanded.lifetime = .keepAlways
        add(expanded)
        let result = app.staticTexts["exampleResult"]
        scrollTo(result, app: app)
        XCTAssertEqual(result.label, "90%")
        XCTAssertEqual(app.staticTexts["exampleOperation"].label, "90.000 ÷ 100.000 × 100 = 90%")
        let representation = app.descendants(matching: .any).matching(identifier: "exampleRepresentation").firstMatch
        scrollToGraph(representation, app: app)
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
        scrollToGraph(live, app: app)
        XCTAssertTrue((live.value as? String ?? "").contains("90% de la referencia"))
        // The live ruler belongs to the result, before all three action buttons.
        XCTAssertLessThan(live.frame.midY, app.buttons["saveCalculation"].frame.midY)
        XCTAssertLessThan(live.frame.midY, app.buttons["copyResult"].frame.midY)
        XCTAssertLessThan(live.frame.midY, app.buttons["clearCalculation"].frame.midY)
        let chart = XCTAttachment(screenshot: app.screenshot())
        chart.name = "porcentajes-representacion-real"
        chart.lifetime = .keepAlways
        add(chart)
        // Collapsing the example must not change the live inputs or result.
        scrollTo(heading, app: app)
        heading.tap()
        XCTAssertFalse(app.staticTexts["exampleResult"].exists)
        XCTAssertEqual(heading.value as? String, "Contraído")
        XCTAssertLessThan(app.buttons["clearCalculation"].frame.midY, heading.frame.midY)
        let liveCollapsed = XCTAttachment(screenshot: app.screenshot())
        liveCollapsed.name = "ejemplo-contraido-con-resultado"
        liveCollapsed.lifetime = .keepAlways
        add(liveCollapsed)
        for _ in 0..<6 where !first.isHittable { app.swipeDown() }
        XCTAssertEqual(first.value as? String, "100000")
        XCTAssertEqual(app.textFields["input1"].value as? String, "90000")
        XCTAssertTrue(app.staticTexts["resultPrimary"].label.contains("90%"))
        app.tabBars.buttons["Historial"].tap()
        XCTAssertTrue(app.staticTexts["Sin cálculos guardados"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func scrollToGraph(_ graph: XCUIElement, app: XCUIApplication) {
        // Place the entire chart above the floating tab bar for a useful screenshot.
        for _ in 0..<6 {
            if graph.exists, graph.frame.maxY < app.tabBars.firstMatch.frame.minY - 20,
               graph.frame.minY > app.navigationBars.firstMatch.frame.maxY {
                break
            }
            let top = app.navigationBars.firstMatch.frame.maxY
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.40))
            if graph.exists && graph.frame.minY < top {
                to.press(forDuration: 0.1, thenDragTo: from)
            } else {
                from.press(forDuration: 0.1, thenDragTo: to)
            }
        }
        XCTAssertTrue(graph.exists && graph.isHittable)
        XCTAssertLessThan(graph.frame.maxY, app.tabBars.firstMatch.frame.minY)
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, app: XCUIApplication) {
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "No se encontró el elemento visible")
    }
}
