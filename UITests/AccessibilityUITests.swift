import XCTest

final class AccessibilityUITests: XCTestCase {
    @MainActor
    func testCalculatorAccessibilityAudit() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.buttons["calculationMode"].waitForExistence(timeout: 10))

        let auditTypes: XCUIAccessibilityAuditType = [.contrast, .hitRegion, .textClipped, .sufficientElementDescription]
        // Native disabled controls use the system's dimmed appearance.
        // Only ignore a contrast finding for these three actions when the
        // corresponding button is actually disabled. All other findings fail.
        let disabledActions = ["Guardar": "saveCalculation", "Copiar": "copyResult", "Limpiar": "clearCalculation"]
        try app.performAccessibilityAudit(for: auditTypes) { issue in
            if issue.auditType == .contrast,
               let label = issue.element?.label,
               let identifier = disabledActions[label] {
                let button = app.buttons[identifier]
                if button.exists && !button.isEnabled {
                    print("Contraste de control nativo desactivado, excepción específica: \(label)")
                    return true
                }
            }
            print("Hallazgo de accesibilidad: \(issue.compactDescription), \(issue.element?.label ?? "sin etiqueta")")
            return false
        }

        // A compact, stable coverage screen has all result controls visible
        // without scrolling partial chips or text under the floating bars.
        app.buttons["calculationMode"].tap()
        let ratio = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Qué porcentaje representa")).firstMatch
        XCTAssertTrue(ratio.waitForExistence(timeout: 10))
        ratio.tap()
        let first = app.textFields["input0"]
        first.tap(); first.typeText("100000")
        let second = app.textFields["input1"]
        second.tap(); second.typeText("90000")
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        if !app.buttons["copyResult"].isHittable { app.swipeUp() }
        XCTAssertTrue(app.buttons["copyResult"].isHittable)
        XCTAssertTrue(app.buttons["copyResult"].isEnabled)
        XCTAssertTrue(app.buttons["clearCalculation"].isEnabled)
        XCTAssertTrue(app.buttons["saveCalculation"].isEnabled)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "auditoria-acciones-activas"
        capture.lifetime = .keepAlways
        add(capture)
        // A populated calculator must pass the same audit without exclusions.
        try app.performAccessibilityAudit(for: auditTypes) { issue in
            print("Hallazgo de accesibilidad (resultado activo): \(issue.detailedDescription), \(issue.element?.label ?? "sin etiqueta"), frame: \(String(describing: issue.element?.frame))")
            return false
        }
    }
}
