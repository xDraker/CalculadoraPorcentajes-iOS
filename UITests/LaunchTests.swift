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

    @MainActor
    func testReferenceEntryOrderAndResults() {
        exerciseReferenceModes(appearance: "light")
    }

    @MainActor
    func testReferenceEntryOrderAndResultsDarkAppearance() {
        exerciseReferenceModes(appearance: "dark")
    }

    @MainActor
    private func exerciseReferenceModes(appearance: String) {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-appearance", appearance, "-numberStyle", "chilean",
                               "-decimalPlaces", "2", "-usesGrouping", "YES", "-hapticsEnabled", "NO"]
        app.launch()
        let menu = app.buttons["calculationMode"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))

        let cases: [(String, [String], [String], String)] = [
            ("Porcentaje de una cantidad", ["input1", "input0"], ["19", "250"], "47,5"),
            ("Cantidad total", ["input1", "input0"], ["25", "75"], "300"),
            ("Qué porcentaje representa", ["input0", "input1"], ["100000", "90000"], "90%"),
            ("Equivalencia porcentual", ["input1", "input0", "input2"], ["40", "120", "60"], "180"),
            ("Descuento", ["input0", "input1"], ["400", "15"], "340"),
            ("Aumento", ["input0", "input1"], ["320", "25"], "400"),
            ("Variación porcentual", ["input0", "input1"], ["200", "150"], "-25%")
        ]
        for (offset, item) in cases.enumerated() {
            let (title, ids, values, expected) = item
            if offset > 0 {
                for _ in 0..<5 where !menu.isHittable { app.swipeDown() }
                XCTAssertTrue(menu.isHittable)
                menu.tap()
                let option = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
                XCTAssertTrue(option.waitForExistence(timeout: 10), title)
                option.tap()
            }
            let fields = ids.map { app.textFields[$0] }
            for field in fields { XCTAssertTrue(field.waitForExistence(timeout: 10), title) }
            let description = app.staticTexts["calculationDescription"]
            XCTAssertTrue(description.waitForExistence(timeout: 10), title)
            XCTAssertFalse(description.label.isEmpty, title)
            XCTAssertFalse(description.label.hasPrefix("Descripción: "), title)
            for index in 1..<fields.count {
                let previous = fields[index - 1].frame
                let current = fields[index].frame
                if abs(previous.midY - current.midY) < 12 {
                    XCTAssertLessThan(previous.midX, current.midX, title)
                } else {
                    XCTAssertLessThan(previous.midY, current.midY, title)
                }
            }
            for (field, value) in zip(fields, values) {
                for _ in 0..<4 where !field.isHittable { app.swipeUp() }
                XCTAssertTrue(field.isHittable, title)
                field.tap()
                field.typeText(value)
                let done = app.buttons["closeKeyboard"]
                if done.exists { done.tap() }
            }
            let result = app.staticTexts["resultPrimary"]
            for _ in 0..<5 where !result.isHittable { app.swipeUp() }
            XCTAssertTrue(result.waitForExistence(timeout: 10), title)
            XCTAssertEqual(result.label.components(separatedBy: ". Proporción: ").first,
                           "Resultado: " + expected, title)
            XCTAssertEqual(app.staticTexts.matching(identifier: "resultPrimary").count, 1)
            XCTAssertFalse(app.textFields["resultPrimary"].exists, "El resultado no se debe editar")
            XCTAssertGreaterThanOrEqual(result.frame.minY, fields.last!.frame.minY - 8, title)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "orden-referencia-\(appearance)-\(offset + 1)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        app.tabBars.buttons["Ajustes"].tap()
        let appearancePicker = app.buttons["appearancePicker"]
        XCTAssertTrue(appearancePicker.waitForExistence(timeout: 10))
        let expectedTheme = appearance == "dark" ? "Oscura" : "Clara"
        XCTAssertTrue("\(appearancePicker.label) \(appearancePicker.value ?? "")".contains(expectedTheme))
        let version = app.descendants(matching: .any).matching(identifier: "appVersion").firstMatch
        for _ in 0..<6 where !version.isHittable { app.swipeUp() }
        XCTAssertTrue(version.waitForExistence(timeout: 10))
        XCTAssertEqual(version.value as? String, "1.1.2")
    }
}
