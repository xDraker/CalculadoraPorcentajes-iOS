import Foundation
import XCTest
@testable import Porcentajes

final class PercentageCalculatorTests: XCTestCase {
    private func value(_ mode: CalculationMode, _ numbers: [Decimal]) throws -> Decimal {
        try PercentageCalculator.calculate(mode, inputs: numbers).value
    }

    func testSevenModes() throws {
        XCTAssertEqual(try value(.percentOf, [200, 20]), 40)
        XCTAssertEqual(try value(.ratio, [200, 40]), 20)
        XCTAssertEqual(try value(.total, [20, 10]), 200)
        XCTAssertEqual(try value(.discount, [60, 10]), 54)
        XCTAssertEqual(try value(.increase, [60, 10]), 66)
        XCTAssertEqual(try value(.variation, [10, 5]), -50)
        XCTAssertEqual(try value(.equivalence, [10, 60, 30]), 5)
    }

    func testCoverageAndComplement() throws {
        let result = try PercentageCalculator.calculate(.ratio, text: ["100.000", "90.000"])
        XCTAssertEqual(result.value, 90)
        XCTAssertEqual(result.unit, .percent)
        XCTAssertEqual(result.details, [
            .init(label: "Restante", value: 10_000, unit: .quantity),
            .init(label: "Porcentaje restante", value: 10, unit: .percent)
        ])
        XCTAssertEqual(result.visualPercentage, 90)
        XCTAssertFalse(result.isApproximate)
        XCTAssertEqual(DecimalDisplay.result(result.value, unit: result.unit), "90%")
        XCTAssertEqual(DecimalDisplay.string(result.details[0].value), "10.000")
    }

    func testSignedAndAboveHundred() throws {
        XCTAssertEqual(try value(.percentOf, [-200, 20]), -40)
        XCTAssertEqual(try value(.discount, [100, 150]), -50)
        XCTAssertEqual(try value(.increase, [100, -10]), 90)
        XCTAssertEqual(try value(.variation, [-100, -50]), -50)
        XCTAssertEqual(try value(.equivalence, [10, -50, 100]), -20)
        let result = try PercentageCalculator.calculate(.ratio, inputs: [100, 140])
        XCTAssertEqual(result.value, 140)
        XCTAssertEqual(result.details[0].value, -40)
        XCTAssertNil(result.visualPercentage)
    }

    func testZeroAndDivisionByZero() throws {
        XCTAssertEqual(try value(.percentOf, [0, 0]), 0)
        XCTAssertEqual(try value(.ratio, [100, 0]), 0)
        XCTAssertEqual(try value(.total, [0, 20]), 0)
        XCTAssertEqual(try value(.discount, [7, 100]), 0)
        XCTAssertEqual(try value(.variation, [7, 7]), 0)
        let cases: [(CalculationMode, [Decimal])] = [
            (.ratio, [0, 0]), (.total, [0, 0]), (.variation, [0, 10]), (.equivalence, [0, 0, 30])
        ]
        for (mode, fields) in cases {
            XCTAssertThrowsError(try value(mode, fields)) { XCTAssertEqual($0 as? CalculationError, .divisionByZero) }
        }
    }

    func testDecimalsAndPrecision() throws {
        XCTAssertEqual(try PercentageCalculator.calculate(.percentOf, text: ["0,3", "10"]).value,
                       try DecimalInput.parse("0,03"))
        let third = try PercentageCalculator.calculate(.ratio, inputs: [3, 1])
        XCTAssertEqual(DecimalDisplay.result(third.value, unit: third.unit), "33,33%")
        XCTAssertEqual(try value(.percentOf, [try DecimalInput.parse("123456789012345678901234567890"), 100]),
                       try DecimalInput.parse("123456789012345678901234567890"))
        let almost = try PercentageCalculator.calculate(.total, inputs: [1, 3])
        XCTAssertEqual(DecimalDisplay.string(almost.value, decimals: 8), "33,33333333")
    }

    func testOverflowUnderflowAndArity() throws {
        let huge = try XCTUnwrap(Decimal(string: "1e120", locale: Locale(identifier: "en_US_POSIX")))
        let tiny = try XCTUnwrap(Decimal(string: "1e-120", locale: Locale(identifier: "en_US_POSIX")))
        XCTAssertNotEqual(tiny, .zero)
        XCTAssertThrowsError(try value(.percentOf, [huge, huge])) { XCTAssertEqual($0 as? CalculationError, .overflow) }
        XCTAssertThrowsError(try value(.percentOf, [tiny, tiny])) { XCTAssertEqual($0 as? CalculationError, .underflow) }
        XCTAssertEqual(try value(.percentOf, [huge, 100]), huge)
        XCTAssertThrowsError(try value(.equivalence, [1, 2])) { XCTAssertEqual($0 as? CalculationError, .invalidArity) }
        XCTAssertThrowsError(try value(.percentOf, [NSDecimalNumber.notANumber.decimalValue, 20])) { XCTAssertEqual($0 as? CalculationError, .invalidInput) }
    }

    func testStrictInputAndSeparators() throws {
        XCTAssertEqual(try DecimalInput.parse("100.000,25"), try DecimalInput.parse("100000,25"))
        XCTAssertEqual(try DecimalInput.parse("1,234.56", style: .international), try DecimalInput.parse("1.234,56"))
        XCTAssertEqual(try DecimalInput.parse(" −1.234,5 "), try DecimalInput.parse("-1234,5"))
        XCTAssertEqual(try DecimalInput.parse(",5"), try DecimalInput.parse("0,5"))
        for invalid in ["1.2", "12.34,5", "1.234.56", "1,2,3", "10foo", "NaN", "1e5", "-", "+", ".", ",", "2,", "1 000", "1_000"] {
            XCTAssertThrowsError(try DecimalInput.parse(invalid), invalid)
        }
        XCTAssertThrowsError(try DecimalInput.parse("   ")) { XCTAssertEqual($0 as? CalculationError, .emptyField) }
        XCTAssertThrowsError(try DecimalInput.parse(String(repeating: "9", count: 39))) {
            XCTAssertEqual($0 as? CalculationError, .tooManyDigits)
        }
    }

    func testDisplayWithoutDoubleRounding() throws {
        let n = try DecimalInput.parse("123456789012345678901234567890,125")
        XCTAssertEqual(DecimalDisplay.string(n), "123.456.789.012.345.678.901.234.567.890,13")
        XCTAssertEqual(DecimalDisplay.string(try DecimalInput.parse("-1,005")), "-1,01")
        XCTAssertEqual(DecimalDisplay.string(try DecimalInput.parse("1.234,5"), style: .international), "1,234.5")
        XCTAssertEqual(DecimalDisplay.string(try DecimalInput.parse("1000,50"), grouped: false), "1000,5")
        XCTAssertEqual(DecimalDisplay.string(try DecimalInput.parse("0,000001"), decimals: 6), "0,000001")
    }
}
