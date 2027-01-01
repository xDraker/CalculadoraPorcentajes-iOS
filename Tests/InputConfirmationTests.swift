import Foundation
import XCTest
@testable import Porcentajes

final class InputConfirmationTests: XCTestCase {
    @MainActor
    func testAmbiguousValueSuppressesSnapshotUntilExplicitChoice() async throws {
        let model = CalculatorViewModel()
        model.updateInput("1", at: 0)
        model.updateInput("10", at: 1)
        XCTAssertNotNil(model.snapshot)

        model.updateInput("0.125", at: 0)
        XCTAssertTrue(model.hasPendingConfirmation)
        XCTAssertEqual(model.alternative(at: 0)?.current, "125")
        XCTAssertEqual(model.alternative(at: 0)?.other, "0,125")
        XCTAssertNil(model.snapshot)
        XCTAssertNil(model.resultText)
        XCTAssertNil(model.fullResultText)
        XCTAssertNil(model.representation)

        model.resolveInput(at: 0, useOther: true)
        XCTAssertEqual(model.input(at: 0), "0,125")
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs.first, try DecimalInput.parse("0,125"))
        XCTAssertEqual(model.fullResultText, "0,0125")
        // Confirming the decimal must not create an endless second question.
        model.updateInput("20", at: 1)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.fullResultText, "0,025")
        // A change to the confirmed operand does require a new decision.
        model.updateInput("0,126", at: 0)
        XCTAssertTrue(model.hasPendingConfirmation)
        XCTAssertNil(model.snapshot)
    }

    @MainActor
    func testGroupedValuesAndEveryOperandCanBeConfirmedIndependently() async throws {
        let model = CalculatorViewModel()
        model.selectMode(.equivalence)
        model.updateInput("1.234", at: 0)
        model.updateInput("4,000", at: 1)
        model.updateInput("8,000", at: 2)
        XCTAssertTrue(model.hasPendingConfirmation)
        XCTAssertNotNil(model.alternative(at: 0))
        XCTAssertNotNil(model.alternative(at: 1))
        XCTAssertNotNil(model.alternative(at: 2))
        model.resolveInput(at: 0, useOther: false)
        XCTAssertEqual(model.input(at: 0), "1234")
        XCTAssertNil(model.snapshot)
        model.resolveInput(at: 1, useOther: false)
        XCTAssertEqual(model.input(at: 1), "4")
        XCTAssertNil(model.snapshot)
        model.resolveInput(at: 2, useOther: false)
        XCTAssertEqual(model.input(at: 2), "8")
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, [1234, 4, 8])
        XCTAssertEqual(model.resultText, "2.468")
    }

    @MainActor
    func testForeignKeyboardFormatRequiresConversionAndIncompleteInputDoesNotCalculate() async throws {
        let model = CalculatorViewModel()
        model.updateInput("100", at: 1)
        model.updateInput("12.", at: 0)
        XCTAssertNil(model.snapshot)
        XCTAssertNil(model.errorMessage)
        XCTAssertFalse(model.hasPendingConfirmation)
        model.updateInput("1,234.56", at: 0)
        XCTAssertNil(model.snapshot)
        XCTAssertNil(model.alternative(at: 0)?.current)
        XCTAssertEqual(model.alternative(at: 0)?.other, "1234,56")
        model.resolveInput(at: 0, useOther: false)
        XCTAssertNil(model.snapshot)
        model.resolveInput(at: 0, useOther: true)
        XCTAssertEqual(model.input(at: 0), "1234,56")
        XCTAssertEqual(model.snapshot?.inputs.first, try DecimalInput.parse("1234,56"))
        model.updateInput("1.2.3", at: 0)
        XCTAssertNotNil(model.errorMessage)
        XCTAssertNil(model.snapshot)
        XCTAssertFalse(model.hasPendingConfirmation)
        // Identical interpretations of zero don't need a question.
        model.updateInput("0.000", at: 0)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.resultText, "0")
    }

    @MainActor
    func testUnresolvedDraftRemainsPendingAcrossModeChangesUndoAndLocale() async throws {
        let model = CalculatorViewModel()
        model.updateInput("100", at: 1)
        model.updateInput("0.125", at: 0)
        model.selectMode(.ratio)
        model.applyPreferences(style: .international, decimals: 4, grouping: false, haptics: false, quick: [])
        model.selectMode(.percentOf)
        XCTAssertEqual(model.input(at: 0), "0,125")
        XCTAssertTrue(model.hasPendingConfirmation)
        XCTAssertNil(model.snapshot)
        model.clear()
        XCTAssertFalse(model.hasPendingConfirmation)
        model.undoClear()
        XCTAssertTrue(model.hasPendingConfirmation)
        XCTAssertEqual(model.alternative(at: 0)?.current, "125")
        XCTAssertEqual(model.alternative(at: 0)?.other, "0.125")
        model.resolveInput(at: 0, useOther: true)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs.first, try DecimalInput.parse("0.125", style: .international))
        model.clear()
        model.applyPreferences(style: .chilean, decimals: 4, grouping: false, haptics: false, quick: [])
        model.undoClear()
        XCTAssertEqual(model.input(at: 0), "0,125")
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.fullResultText, "0,125")
        model.selectMode(.ratio)
        model.selectMode(.percentOf)
        XCTAssertEqual(model.fullResultText, "0,125")
    }

    @MainActor
    func testProgrammaticKnownValuesAndSignControlRemainTrusted() async throws {
        let model = CalculatorViewModel()
        let precise = try DecimalInput.parse("0,125")
        let inputs: [Decimal] = [100, precise]
        let known = CalculationSnapshot(mode: .percentOf, inputs: inputs,
                                        result: try PercentageCalculator.calculate(.percentOf, inputs: inputs))
        model.restore(known)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, inputs)
        model.toggleSign(at: 1)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, [100, -precise])
        model.useQuickPercentage(precise, focusedIndex: 1)
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, inputs)
        model.applyPreferences(style: .international, decimals: 4, grouping: false, haptics: false, quick: [])
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, inputs)
        model.loadExample()
        XCTAssertFalse(model.hasPendingConfirmation)
        XCTAssertEqual(model.snapshot?.inputs, CalculationExample.forMode(.percentOf).inputs)
    }
}
