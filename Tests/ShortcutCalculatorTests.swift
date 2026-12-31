import Foundation
import XCTest
@testable import Porcentajes

final class ShortcutCalculatorTests: XCTestCase {
    func testShortcutAllModes() throws {
        let cases: [(ShortcutMode, String, String, String?, String)] = [
            (.percentOf, "200", "19", nil, "38"),
            (.ratio, "100.000", "90.000", nil, "90%"),
            (.total, "20", "10", nil, "200"),
            (.discount, "60", "10", nil, "54"),
            (.increase, "60", "10", nil, "66"),
            (.variation, "10", "5", nil, "-50%"),
            (.equivalence, "10", "60", "30", "5")
        ]
        for (mode, first, second, third, expected) in cases {
            XCTAssertEqual(try ShortcutCalculator.calculate(mode: mode, first: first, second: second, third: third).primary,
                           expected)
        }
    }

    func testShortcutCoverageAndPreferences() throws {
        let coverage = try ShortcutCalculator.calculate(mode: .ratio, first: "100.000", second: "90.000")
        XCTAssertEqual(coverage.primary, "90%")
        XCTAssertTrue(coverage.dialog.contains("Restante: 10.000"))
        XCTAssertTrue(coverage.dialog.contains("Porcentaje restante: 10%"))
        let precise = try ShortcutCalculator.calculate(mode: .percentOf, first: "1,234.5", second: "10",
                                                        style: .international, decimals: 3, grouped: false)
        XCTAssertEqual(precise.primary, "123.45")
    }

    func testShortcutErrors() {
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .ratio, first: "0", second: "1")) {
            XCTAssertEqual($0 as? CalculationError, .divisionByZero)
        }
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .equivalence, first: "10", second: "60")) {
            XCTAssertEqual($0 as? CalculationError, .emptyField)
        }
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .percentOf, first: "1foo", second: "10"))
    }

    func testShortcutPrecisionAndKnownPart() throws {
        let small = try ShortcutCalculator.calculate(mode: .percentOf, first: "0,1", second: "1")
        XCTAssertEqual(small.primary, "0,001")
        let rounded = try ShortcutCalculator.calculate(mode: .percentOf, first: "1,23", second: "19")
        XCTAssertEqual(rounded.primary, "0,23")
        XCTAssertTrue(rounded.dialog.contains("redondeó"))
        XCTAssertEqual(try ShortcutCalculator.calculate(mode: .equivalence, first: "120",
                                                        second: "40", third: "60").primary, "180")
        XCTAssertEqual(try ShortcutCalculator.calculate(mode: .total, first: "75", second: "25").primary, "300")
    }

    func testIntentCallsTheLocalEngine() async throws {
        var intent = CalculatePercentageIntent()
        intent.mode = .percentOf
        intent.first = "200"
        intent.second = "19"
        let output = try await intent.perform()
        XCTAssertEqual(output.value, "38")
    }
}
