import XCTest

final class AccessibilityUITests: XCTestCase {
    @MainActor
    func testCalculatorAccessibilityAudit() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.buttons["calculationMode"].waitForExistence(timeout: 10))
        try app.performAccessibilityAudit(for: [.contrast, .hitRegion, .textClipped, .sufficientElementDescription])
    }
}
