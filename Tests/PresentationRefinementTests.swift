import Foundation
import XCTest
@testable import Porcentajes

final class PresentationRefinementTests: XCTestCase {
    func testSecondaryValuesIdentifyPresentationRounding() throws {
        let value = try DecimalInput.parse("0,2337")
        let formatted = PresentedCalculationValue(value, unit: .quantity, style: .chilean, decimals: 2, grouped: true)
        XCTAssertTrue(formatted.isRounded)
        XCTAssertEqual(formatted.visible, "≈ 0,23")
        XCTAssertEqual(formatted.spoken, "Aproximadamente 0,23")

        let percent = PresentedCalculationValue(90, unit: .percent, style: .international, decimals: 2, grouped: true)
        XCTAssertFalse(percent.isRounded)
        XCTAssertEqual(percent.visible, "90%")
        XCTAssertEqual(percent.spoken, "90%")

        let tiny = PresentedCalculationValue(Decimal(string: "0.001")!, unit: .quantity,
                                             style: .chilean, decimals: 2, grouped: false)
        XCTAssertFalse(tiny.isRounded)
        XCTAssertEqual(tiny.visible, "0,001")
    }

    func testInterpretationOfPercentagesAboveOneHundred() throws {
        for (mode, inputs) in [(CalculationMode.percentOf, [Decimal(100), Decimal(125)]),
                              (.ratio, [100, 125]), (.total, [100, 125])] {
            let result = try PercentageCalculator.calculate(mode, inputs: inputs)
            let snapshot = CalculationSnapshot(mode: mode, inputs: inputs, result: result)
            XCTAssertEqual(result.details.last?.value, -25)
            XCTAssertEqual(result.details.last?.label, "Porcentaje restante")
            XCTAssertTrue(snapshot.interpretationNote?.contains("supera el 100%") == true)
        }
        let exact = try snapshot(.ratio, [100, 100])
        XCTAssertNil(exact.interpretationNote)
        XCTAssertNil(try snapshot(.percentOf, [100, 80]).interpretationNote)
    }

    func testInterpretationOfNegativeResultsAndBase() throws {
        let discount = try snapshot(.discount, [100, 125])
        XCTAssertEqual(discount.result.value, -25)
        XCTAssertTrue(discount.interpretationNote?.contains("precio final negativo") == true)
        XCTAssertNil(try snapshot(.discount, [100, 25]).interpretationNote)

        let negativeBase = try snapshot(.variation, [-100, -50])
        XCTAssertEqual(negativeBase.result.value, -50)
        XCTAssertTrue(negativeBase.interpretationNote?.contains("base es negativa") == true)
        XCTAssertNil(try snapshot(.variation, [100, 50]).interpretationNote)
    }

    func testQuickListReportsExactFailingPosition() throws {
        XCTAssertThrowsError(try QuickPercentagesPolicy.parse("5; 19; texto", style: .chilean)) {
            XCTAssertEqual($0 as? QuickPercentagesIssue, .invalidValue(position: 3, reason: .invalidInput))
            XCTAssertTrue($0.localizedDescription.contains("3"))
        }
        XCTAssertThrowsError(try QuickPercentagesPolicy.parse("5; ; 19", style: .chilean)) {
            XCTAssertEqual($0 as? QuickPercentagesIssue, .invalidValue(position: 2, reason: .emptyField))
        }
        let overLimit = Array(repeating: "1", count: 25).joined(separator: ";")
        XCTAssertThrowsError(try QuickPercentagesPolicy.parse(overLimit, style: .chilean)) {
            XCTAssertEqual($0 as? QuickPercentagesIssue, .count)
        }
    }

    func testQuickDraftRetainsIncompleteAndValidValuesAcrossFormats() throws {
        let raw = "5; 1.234,50; -2,5; 19; 19"
        let original = try QuickPercentagesPolicy.parse(raw, style: .chilean)
        let reformatted = QuickPercentagesPolicy.reformatDraft(raw, from: .chilean, to: .international)
        XCTAssertEqual(reformatted, "5; 1,234.50; -2.5; 19; 19")
        XCTAssertEqual(try QuickPercentagesPolicy.parse(reformatted, style: .international), original)
        XCTAssertEqual(QuickPercentagesPolicy.text(original, style: .international), "5; 1234.5; -2.5; 19")

        let incomplete = "5; 12,; -; inválido.;"
        let alternate = QuickPercentagesPolicy.reformatDraft(incomplete, from: .chilean, to: .international)
        XCTAssertEqual(alternate, "5; 12.; -; inválido,;")
        XCTAssertEqual(QuickPercentagesPolicy.reformatDraft(alternate, from: .international, to: .chilean), incomplete)
        XCTAssertThrowsError(try QuickPercentagesPolicy.parse(alternate, style: .international))
    }

    private func snapshot(_ mode: CalculationMode, _ inputs: [Decimal]) throws -> CalculationSnapshot {
        .init(mode: mode, inputs: inputs, result: try PercentageCalculator.calculate(mode, inputs: inputs))
    }
}
