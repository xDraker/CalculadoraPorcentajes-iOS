import Foundation
import XCTest
@testable import Porcentajes

final class CorrectionTests: XCTestCase {
    func testNonzeroNeverDisplaysAsZero() throws {
        for style in NumberStyle.allCases {
            for scale in [0, 2, 6, 12] {
                for sign in [-1, 1] {
                    let value = Decimal(sign: sign < 0 ? .minus : .plus, exponent: -scale - 1, significand: 1)
                    let text = DecimalDisplay.string(value, style: style, decimals: scale)
                    XCTAssertEqual(try DecimalInput.parse(text, style: style), value)
                }
            }
        }
        XCTAssertEqual(DecimalDisplay.string(0), "0")
        let tiny = Decimal(sign: .plus, exponent: -40, significand: 1)
        XCTAssertEqual(DecimalDisplay.result(tiny, unit: .percent), "0," + String(repeating: "0", count: 39) + "1%")
    }

    @MainActor
    func testDisplayRoundingDoesNotAlterSnapshot() async throws {
        let model = CalculatorViewModel()
        model.updateInput("1,23", at: 0)
        model.updateInput("19", at: 1)
        XCTAssertEqual(model.resultText, "0,23")
        XCTAssertEqual(model.fullResultText, "0,2337")
        XCTAssertTrue(model.isRounded)
        XCTAssertEqual(model.snapshot?.result.value, try DecimalInput.parse("0,2337"))
        XCTAssertEqual(model.result?.isApproximate, false)
        model.updateInput("0,1", at: 0)
        model.updateInput("1", at: 1)
        XCTAssertEqual(model.resultText, "0,001")
        XCTAssertFalse(model.isRounded)
    }

    @MainActor
    func testDraftsUndoAndStyleConversion() async {
        let model = CalculatorViewModel()
        model.updateInput("12,", at: 0)
        model.updateInput("5", at: 1)
        XCTAssertNil(model.result)
        XCTAssertNil(model.errorMessage)
        model.selectMode(.equivalence)
        model.loadExample()
        model.clear()
        XCTAssertNil(model.snapshot)
        XCTAssertNil(model.representation)
        XCTAssertTrue(model.canUndoClear)
        model.applyPreferences(style: .international, decimals: 2, grouping: true, haptics: true, quick: [19])
        model.undoClear()
        XCTAssertEqual(model.resultText, "180")
        model.selectMode(.percentOf)
        XCTAssertEqual(model.inputs, ["12.", "5"])
        model.updateInput("12.5", at: 0)
        XCTAssertEqual(model.fullResultText, "0.625")
        model.selectMode(.equivalence)
        XCTAssertEqual(model.resultText, "180")
        XCTAssertFalse(model.canUndoClear)
    }

    @MainActor
    func testAmbiguousSeparatorsOfferBothReadings() async {
        let model = CalculatorViewModel()
        model.updateInput("0.125", at: 0)
        XCTAssertEqual(model.alternative(at: 0)?.current, "125")
        XCTAssertEqual(model.alternative(at: 0)?.other, "0,125")
        model.updateInput("1.234,56", at: 0)
        XCTAssertNil(model.alternative(at: 0))
        model.applyPreferences(style: .international, decimals: 2, grouping: true, haptics: true, quick: [])
        model.updateInput("1,234", at: 0)
        XCTAssertEqual(model.alternative(at: 0)?.other, "1.234")
    }

    @MainActor
    func testKeyboardAndSummaryForEveryMode() async throws {
        let model = CalculatorViewModel()
        for mode in CalculationMode.allCases {
            model.selectMode(mode)
            model.loadExample()
            let order = mode.presentationFieldIndices
            XCTAssertNil(model.adjacentField(order.first, offset: -1))
            XCTAssertNil(model.adjacentField(order.last, offset: 1))
            for (a, b) in zip(order, order.dropFirst()) {
                XCTAssertEqual(model.adjacentField(a, offset: 1), b)
                XCTAssertEqual(model.adjacentField(b, offset: -1), a)
            }
            let snapshot = try XCTUnwrap(model.snapshot)
            let summary = snapshot.summary(style: .chilean, grouped: false)
            for input in model.inputs { XCTAssertTrue(summary.contains(input)) }
            XCTAssertNotNil(model.representation)
        }
    }
}
