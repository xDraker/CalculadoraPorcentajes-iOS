import Foundation
import XCTest
@testable import Porcentajes

final class ShortcutCalculatorTests: XCTestCase {
    func testShortcutAllModes() throws {
        let cases: [(ShortcutMode, String, String, String?, String)] = [
            (.percentOf, "200", "19", nil, "38"),
            (.ratio, "100000", "90000", nil, "90%"),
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
        let coverage = try ShortcutCalculator.calculate(mode: .ratio, first: "100.000", second: "90.000", inputStyle: .chilean)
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

    func testAutomaticRejectsAmbiguousValuesInEveryOperand() throws {
        for (mode, first, second, third, label) in [
            (ShortcutMode.percentOf, "0.125", "10", nil, "Cantidad de referencia"),
            (.percentOf, "100", "0.125", nil, "Porcentaje (%)"),
            (.equivalence, "100", "25", "0.125", "Nuevo porcentaje (%)")
        ] as [(ShortcutMode, String, String, String?, String)] {
            for style in NumberStyle.allCases {
                XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: mode, first: first, second: second,
                                                                      third: third, style: style)) {
                    guard let error = $0 as? AmbiguousShortcutInput else {
                        return XCTFail("Se esperaba una entrada ambigua: \($0)")
                    }
                    XCTAssertEqual(error.field, label)
                    XCTAssertEqual(error.text, "0.125")
                    XCTAssertEqual(error.chilean, "125")
                    XCTAssertEqual(error.international, style == .chilean ? "0,125" : "0.125")
                    XCTAssertTrue(error.localizedDescription.contains("Selecciona explícitamente"))
                }
            }
        }
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .ratio, first: "100.000", second: "90.000"))
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .discount, first: "-1,234", second: "10"))
    }

    func testExplicitInputFormatIsIndependentOfOutputStyle() throws {
        let chilean = try ShortcutCalculator.calculate(mode: .percentOf, first: "0.125", second: "10",
                                                       decimals: 4, inputStyle: .chilean)
        let international = try ShortcutCalculator.calculate(mode: .percentOf, first: "0.125", second: "10",
                                                             decimals: 4, inputStyle: .international)
        XCTAssertEqual(chilean.primary, "12,5")
        XCTAssertEqual(international.primary, "0,0125")
        let formatted = try ShortcutCalculator.calculate(mode: .percentOf, first: "1.234,56", second: "10",
                                                         style: .international, decimals: 3, inputStyle: .chilean)
        XCTAssertEqual(formatted.primary, "123.456")
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .percentOf, first: "1.234,56", second: "10",
                                                              inputStyle: .international))
    }

    func testAutomaticAcceptsOnlyUniqueReadings() throws {
        for input in ["1234,56", "1234.56", "1.234,56", "1,234.56"] {
            XCTAssertEqual(try ShortcutCalculator.calculate(mode: .percentOf, first: input, second: "10",
                                                            decimals: 3).primary, "123,456")
        }
        XCTAssertEqual(try ShortcutCalculator.calculate(mode: .percentOf, first: "0.000", second: "10").primary, "0")
        XCTAssertThrowsError(try ShortcutCalculator.calculate(mode: .percentOf, first: "1.2.3", second: "10"))
    }

    func testIntentRejectsAmbiguousAutomaticInput() async throws {
        var intent = CalculatePercentageIntent()
        intent.mode = .percentOf
        intent.first = "0.125"
        intent.second = "10"
        intent.inputFormat = .automatic
        do {
            _ = try await intent.perform()
            XCTFail("Atajos no debe devolver un resultado ambiguo.")
        } catch {
            XCTAssertTrue(error is AmbiguousShortcutInput)
        }
    }

    func testIntentCallsTheLocalEngine() async throws {
        var intent = CalculatePercentageIntent()
        intent.mode = .percentOf
        intent.first = "200"
        intent.second = "19"
        XCTAssertEqual(intent.inputFormat, .automatic)
        let output = try await intent.perform()
        XCTAssertEqual(output.value, "38")
    }
}
