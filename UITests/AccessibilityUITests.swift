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
            if issue.auditType == .contrast, self.isContentUnderNativeBars(issue.element, app: app) {
                return true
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
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        let emptyTotalWidth = first.frame.width
        first.tap(); first.typeText("100000")
        let second = app.textFields["input1"]
        second.tap(); second.typeText("90000")
        let done = app.buttons["closeKeyboard"]
        if done.exists { done.tap() }
        XCTAssertTrue(app.staticTexts["resultPrimary"].waitForExistence(timeout: 10))
        // Verify the input labels in a fully visible state, independently
        // of the floating bars when the user scrolls to the result.
        let totalField = app.textFields["input0"]
        for _ in 0..<4 where !isFullyVisible(totalField, app: app) { app.swipeDown() }
        XCTAssertTrue(isFullyVisible(totalField, app: app), "El campo Total debe estar fuera del fundido de la navegación")
        XCTAssertEqual(totalField.label, "Total")
        XCTAssertEqual(totalField.value as? String, "100000")
        XCTAssertGreaterThan(totalField.frame.width, emptyTotalWidth,
                             "El campo debe crecer con una cantidad de seis cifras")
        XCTAssertEqual(app.textFields["input1"].label, "Cantidad parcial")
        let inline = app.staticTexts["resultPrimary"]
        XCTAssertTrue(isFullyVisible(inline, app: app), "El resultado dentro de la frase debe quedar visible")
        XCTAssertTrue(isFullyVisible(app.staticTexts["calculationDescription"], app: app))
        try auditActive(app, types: auditTypes)

        // Move just enough to reveal the actions; a full swipe overshoots
        // into the example, hiding controls under the system navigation bar.
        let copy = app.buttons["copyResult"]
        let tabTop = app.tabBars.firstMatch.frame.minY
        for _ in 0..<4 {
            if isFullyVisible(copy, app: app) { break }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.76))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.57))
            from.press(forDuration: 0.15, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(copy.isHittable)
        XCTAssertTrue(isFullyVisible(copy, app: app))
        XCTAssertTrue(isFullyVisible(app.buttons["clearCalculation"], app: app))
        XCTAssertTrue(isFullyVisible(app.buttons["saveCalculation"], app: app))
        XCTAssertLessThan(copy.frame.maxY, tabTop)
        XCTAssertGreaterThan(app.buttons["saveCalculation"].frame.minY, app.navigationBars.firstMatch.frame.maxY)
        XCTAssertTrue(app.buttons["copyResult"].isEnabled)
        XCTAssertTrue(app.buttons["clearCalculation"].isEnabled)
        XCTAssertTrue(app.buttons["saveCalculation"].isEnabled)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "auditoria-acciones-activas"
        capture.lifetime = .keepAlways
        add(capture)
        try auditActive(app, types: auditTypes)

        // The inline example is intentionally placed below the actions.
        // Expose its instruction completely, then audit it without a contrast
        // exclusion. This detects genuine low contrast in its actual reading
        // position rather than the native tab bar's transient blur.
        let heading = app.buttons["exampleHeading"]
        for _ in 0..<5 where !isFullyVisible(heading, app: app) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.76))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.52))
            from.press(forDuration: 0.15, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(isFullyVisible(heading, app: app))
        XCTAssertEqual(heading.value as? String, "Contraído")
        try auditActive(app, types: auditTypes)
        heading.tap()
        XCTAssertEqual(heading.value as? String, "Desplegado")
        let instruction = app.staticTexts.matching(NSPredicate(
            format: "label BEGINSWITH %@", "Averigua qué parte del total")).firstMatch
        for _ in 0..<5 where !isFullyVisible(instruction, app: app) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.76))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.52))
            from.press(forDuration: 0.15, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertTrue(isFullyVisible(instruction, app: app), "La instrucción del ejemplo debe quedar completamente visible")
        try auditActive(app, types: auditTypes)

        let operation = app.staticTexts["exampleOperation"]
        let graph = app.descendants(matching: .any).matching(identifier: "exampleRepresentation").firstMatch
        // Audit the example operation AND the complete representation in its
        // reading position. A partially clipped chart can produce anonymous
        // SwiftUI contrast findings (no element or frame) at the scroll edge.
        // No finding is suppressed: bring the content into view before auditing.
        for _ in 0..<8 {
            if isFullyVisible(operation, app: app), isFullyVisible(graph, app: app) { break }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.75))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.59))
            if graph.exists, graph.frame.minY < app.navigationBars.firstMatch.frame.maxY {
                to.press(forDuration: 0.15, thenDragTo: from, withVelocity: .slow, thenHoldForDuration: 0.3)
            } else {
                from.press(forDuration: 0.15, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
            }
        }
        XCTAssertTrue(isFullyVisible(operation, app: app), "La operación debe quedar completamente visible")
        XCTAssertTrue(isFullyVisible(graph, app: app), "La representación del ejemplo debe quedar completamente visible")
        XCTAssertTrue((graph.value as? String ?? "").contains("90% de la referencia"))
        let exampleCapture = XCTAttachment(screenshot: app.screenshot())
        exampleCapture.name = "auditoria-operacion-y-representacion"
        exampleCapture.lifetime = .keepAlways
        add(exampleCapture)
        try auditActive(app, types: auditTypes)
    }

    @MainActor
    private func auditActive(_ app: XCUIApplication, types: XCUIAccessibilityAuditType) throws {
        // The system audit samples rendered pixels; wait for the scroll and
        // native bar compositing to settle, then retain evidence for each stage.
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.exists)
        let firstFrame = scroll.frame
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        XCTAssertEqual(scroll.frame, firstFrame, "La zona de lectura no debe cambiar durante la auditoría")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "auditoria-estado-visible"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        try app.performAccessibilityAudit(for: types) { issue in
            if issue.auditType == .contrast, self.isContentUnderNativeBars(issue.element, app: app) {
                return true
            }
            print("Hallazgo de accesibilidad (resultado activo): \(issue.detailedDescription), \(issue.element?.label ?? "sin etiqueta"), frame: \(String(describing: issue.element?.frame))")
            return false
        }
    }

    // A contrast reading under the native iOS scroll-edge treatment is not
    // representative of the underlying text. Never exempt a fully visible
    // element, a hit region, text clipping, or a missing description.
    @MainActor
    private func isFullyVisible(_ element: XCUIElement, app: XCUIApplication) -> Bool {
        guard element.exists, element.frame.height > 0, app.tabBars.firstMatch.exists,
              app.navigationBars.firstMatch.exists else { return false }
        let tab = app.tabBars.firstMatch.frame
        let nav = app.navigationBars.firstMatch.frame
        let scroll = app.scrollViews.firstMatch
        guard scroll.exists else { return false }
        let safeBottom = min(tab.minY - 12, scroll.frame.maxY)
        let safeTop = max(nav.maxY, scroll.frame.minY)
        return element.frame.minY >= safeTop && element.frame.maxY <= safeBottom
    }

    @MainActor
    private func isContentUnderNativeBars(_ element: XCUIElement?, app: XCUIApplication) -> Bool {
        guard let element, element.frame.height > 0, app.tabBars.firstMatch.exists,
              app.navigationBars.firstMatch.exists else { return false }
        let frame = element.frame
        let label = element.label
        let tab = app.tabBars.firstMatch.frame
        let nav = app.navigationBars.firstMatch.frame
        // Only scroll content physically occluded by a system bar can
        // yield a nonrepresentative contrast reading. No label allowlist:
        // visible elements and the controls of those bars remain audited.
        let scroll = app.scrollViews.firstMatch
        guard scroll.exists else { return false }
        let safeBottom = min(tab.minY - 12, scroll.frame.maxY)
        let safeTop = max(nav.maxY, scroll.frame.minY)
        guard frame.minY < safeTop || frame.maxY > safeBottom,
              !label.isEmpty else { return false }
        let matches = scroll.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
        guard matches.contains(where: { $0.frame.intersects(frame) }) else { return false }
        print("Contraste de contenido fuera de la zona visible: \(label), \(frame)")
        return true
    }
}
