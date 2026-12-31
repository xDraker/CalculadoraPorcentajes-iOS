import XCTest

final class DynamicTypeMatrixUITests: XCTestCase {
    @MainActor
    func testAccessibility1InLightAppearance() {
        exercise(category: "UICTContentSizeCategoryAccessibilityM", appearance: "light", name: "AX1")
    }

    @MainActor
    func testAccessibility3InDarkAppearance() {
        exercise(category: "UICTContentSizeCategoryAccessibilityXL", appearance: "dark", name: "AX3")
    }

    @MainActor
    private func exercise(category: String, appearance: String, name: String) {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-appearance", appearance, "-numberStyle", "chilean",
                               "-decimalPlaces", "2", "-UIPreferredContentSizeCategoryName", category]
        app.launch()
        let heading = app.buttons["exampleHeading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 10))
        scrollTo(heading, app: app)
        heading.tap()
        let load = app.buttons["loadExample"]
        scrollTo(load, app: app)
        load.tap()
        let result = app.staticTexts["resultPrimary"]
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        scrollTo(result, app: app)
        XCTAssertTrue(result.label.hasPrefix("Resultado: 47,5"))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "texto-accesible-" + name + "-" + appearance
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let copy = app.buttons["copyResult"]
        scrollTo(copy, app: app)
        XCTAssertTrue(copy.isEnabled)
        XCTAssertGreaterThanOrEqual(copy.frame.height, 44)
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, app: XCUIApplication) {
        for _ in 0..<14 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, element.identifier)
    }
}
