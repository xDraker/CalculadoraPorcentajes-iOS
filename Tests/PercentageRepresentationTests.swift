import XCTest
@testable import Porcentajes

final class PercentageRepresentationTests: XCTestCase {
    func testAllSevenExamplesUseTrueReferenceAndAmount() throws {
        let expected: [CalculationMode: (Decimal, Decimal, Decimal)] = [
            .percentOf: (250, 47.5, 19), .ratio: (100000, 90000, 90),
            .total: (300, 75, 25), .discount: (400, 340, 85),
            .increase: (320, 400, 125), .variation: (200, 150, 75),
            .equivalence: (300, 180, 60)
        ]
        for mode in CalculationMode.allCases {
            let example = CalculationExample.forMode(mode)
            let result = try XCTUnwrap(example.result)
            let graph = try XCTUnwrap(PercentageRepresentation.make(mode: mode, inputs: example.inputs, result: result))
            let values = try XCTUnwrap(expected[mode])
            XCTAssertEqual(graph.reference, values.0)
            XCTAssertEqual(graph.amount, values.1)
            XCTAssertEqual(graph.percentOfReference, values.2)
            XCTAssertTrue((0...1).contains(graph.fillFraction))
            XCTAssertTrue((0...1).contains(graph.referenceFraction))
        }
    }

    func testOverHundredAndZeroAndNegative() throws {
        func graph(_ values: [Decimal]) throws -> PercentageRepresentation? {
            let result = try PercentageCalculator.calculate(.ratio, inputs: values)
            return PercentageRepresentation.make(mode: .ratio, inputs: values, result: result)
        }
        let over = try XCTUnwrap(graph([100, 150]))
        XCTAssertEqual(over.maximum, 150)
        XCTAssertEqual(over.fillFraction, 1)
        XCTAssertEqual(over.referenceFraction, 2.0 / 3.0, accuracy: 0.000001)
        XCTAssertEqual(over.percentOfReference, 150)
        let zero = try XCTUnwrap(graph([100, 0]))
        XCTAssertEqual(zero.fillFraction, 0)
        XCTAssertNil(try graph([100, -20]))
        XCTAssertNil(try graph([-100, 20]))
    }
}
