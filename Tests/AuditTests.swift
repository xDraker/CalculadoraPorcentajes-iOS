import Foundation
import XCTest
@testable import Porcentajes

final class AuditTests: XCTestCase {
    func testRepeatingDecimalDetection() throws {
        for denominator: Decimal in [3, 6, 7, 9, 11, 13] {
            let result = try PercentageCalculator.calculate(.ratio, inputs: [denominator, 1])
            XCTAssertTrue(result.isApproximate, "Denominador \(denominator)")
        }
        let exact: [(Decimal, Decimal)] = [(8, 1), (6, 3), (4, 2), (100_000, 90_000), (125, 1)]
        for (denominator, numerator) in exact {
            XCTAssertFalse(try PercentageCalculator.calculate(.ratio, inputs: [denominator, numerator]).isApproximate)
        }
        let part = try DecimalInput.parse("0,15"), total = try DecimalInput.parse("0,3")
        XCTAssertFalse(try PercentageCalculator.calculate(.ratio, inputs: [total, part]).isApproximate)
    }

    func testPrecisionAndFiniteness() throws {
        let digits = String(repeating: "9", count: 38)
        let value = try DecimalInput.parse(digits)
        XCTAssertEqual(try PercentageCalculator.calculate(.percentOf, inputs: [value, 100]).value, value)
        XCTAssertEqual(DecimalDisplay.string(value, decimals: 0, grouped: false), digits)
        XCTAssertThrowsError(try DecimalInput.parse(digits + "9"))
        XCTAssertEqual(DecimalDisplay.string(Decimal.nan), "—")
    }

    func testPerformanceAndMemoryOfThousandCalculations() {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
            var sum = Decimal.zero
            for i in 1...1_000 {
                guard let result = try? PercentageCalculator.calculate(.ratio, inputs: [1000, Decimal(i)]) else {
                    XCTFail("Cálculo inválido"); return
                }
                sum += result.value
            }
            XCTAssertEqual(sum, 50_050)
        }
    }

    /// Broader native benchmark: all seven calculation paths, including
    /// derived chart values and recurring Decimal divisions.
    func testPerformanceAndMemoryOfMixedCalculations() throws {
        let cases: [(CalculationMode, [Decimal], Decimal)] = [
            (.percentOf, [250, 19], try DecimalInput.parse("47,5")),
            (.ratio, [100_000, 90_000], 90),
            (.total, [75, 25], 300),
            (.discount, [400, 15], 340),
            (.increase, [320, 25], 400),
            (.variation, [200, 150], -25),
            (.equivalence, [120, 40, 60], 180)
        ]
        let recurring = try PercentageCalculator.calculate(.ratio, inputs: [3, 1])
        XCTAssertTrue(recurring.isApproximate)
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
            for _ in 0..<143 {
                for (mode, inputs, expected) in cases {
                    guard let result = try? PercentageCalculator.calculate(mode, inputs: inputs) else {
                        XCTFail("No se pudo calcular \(mode.rawValue)"); return
                    }
                    XCTAssertEqual(result.value, expected)
                    XCTAssertNotNil(PercentageRepresentation.make(mode: mode, inputs: inputs, result: result))
                    XCTAssertFalse(DecimalDisplay.full(result.value, unit: result.unit, style: .chilean, grouped: true).isEmpty)
                }
                guard let result = try? PercentageCalculator.calculate(.ratio, inputs: [3, 1]) else {
                    XCTFail("El caso periódico debe conservarse"); return
                }
                XCTAssertEqual(result, recurring)
            }
        }
    }
}
