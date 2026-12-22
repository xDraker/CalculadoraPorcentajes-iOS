import Foundation
import XCTest
@testable import Porcentajes

final class AppConfigurationTests: XCTestCase {
    func testSpanishChileanLocale() {
        XCTAssertEqual(AppConfiguration.defaultLocale.language.languageCode?.identifier, "es")
        XCTAssertEqual(AppConfiguration.defaultLocale.region?.identifier, "CL")
        XCTAssertEqual(AppConfiguration.defaultLocale.decimalSeparator, ",")
        XCTAssertEqual(AppConfiguration.defaultLocale.groupingSeparator, ".")
    }

    func testApplicationName() {
        XCTAssertEqual(AppConfiguration.displayName, "Porcentajes")
    }
}
