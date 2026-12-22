import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testLaunchShowsSpanishRootView() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Porcentajes"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Calculadora en preparación"].exists)
    }
}
