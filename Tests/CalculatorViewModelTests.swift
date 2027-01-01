import XCTest
@testable import Porcentajes

final class CalculatorViewModelTests: XCTestCase {
    @MainActor
    func testLiveResultAndClear() {
        let model = CalculatorViewModel()
        model.selectMode(.ratio)
        model.updateInput("100.000", at: 0)
        XCTAssertNil(model.result)
        model.updateInput("90.000", at: 1)
        XCTAssertNil(model.result)
        model.resolveInput(at: 0, useOther: false)
        XCTAssertNil(model.result)
        model.resolveInput(at: 1, useOther: false)
        XCTAssertEqual(model.resultText, "90%")
        XCTAssertEqual(model.result?.details.first?.value, 10_000)
        model.clear()
        XCTAssertEqual(model.inputs, ["", ""])
        XCTAssertNil(model.result)
    }

    @MainActor
    func testQuickPercentageAndInputEditing() {
        let model = CalculatorViewModel()
        model.updateInput("200", at: 0)
        model.useQuickPercentage(19, focusedIndex: 0)
        XCTAssertEqual(model.resultText, "38")
        model.selectMode(.equivalence)
        XCTAssertEqual(model.inputs.count, 3)
        model.updateInput("10", at: 0)
        model.useQuickPercentage(50, focusedIndex: 1)
        model.useQuickPercentage(100, focusedIndex: 2)
        XCTAssertEqual(model.resultText, "20")
        model.toggleSign(at: 0)
        XCTAssertEqual(model.resultText, "-20")
        model.insertDecimal(at: 0)
        model.updateInput("-10,5", at: 0)
        XCTAssertEqual(model.resultText, "-21")
    }

    @MainActor
    func testInvalidInputClearsStaleValue() {
        let model = CalculatorViewModel()
        model.selectMode(.ratio)
        model.updateInput("100", at: 0)
        model.updateInput("90", at: 1)
        XCTAssertEqual(model.resultText, "90%")
        model.updateInput("0", at: 0)
        XCTAssertNil(model.result)
        XCTAssertNotNil(model.errorMessage)
        model.updateInput("", at: 0)
        XCTAssertNil(model.errorMessage)
    }

    @MainActor
    func testReferencePresentationOrderPreservesCanonicalOperandsAndSnapshots() {
        let expected: [(CalculationMode, [Int], [String], String)] = [
            (.percentOf, [1, 0], ["19", "250"], "47,5"),
            (.total, [1, 0], ["25", "75"], "300"),
            (.ratio, [0, 1], ["100000", "90000"], "90%"),
            (.equivalence, [1, 0, 2], ["40", "120", "60"], "180"),
            (.discount, [0, 1], ["400", "15"], "340"),
            (.increase, [0, 1], ["320", "25"], "400"),
            (.variation, [0, 1], ["200", "150"], "-25%")
        ]
        XCTAssertEqual(CalculationMode.presentationOrder, expected.map { $0.0 })
        XCTAssertEqual(Set(CalculationMode.presentationOrder), Set(CalculationMode.allCases))
        let model = CalculatorViewModel()
        for (mode, indices, values, result) in expected {
            model.selectMode(mode)
            model.clear()
            XCTAssertEqual(mode.presentationFieldIndices, indices)
            XCTAssertEqual(indices.sorted(), Array(mode.fieldLabels.indices))
            for (index, value) in zip(indices, values) {
                XCTAssertFalse(mode.presentationFieldLabel(at: index).isEmpty)
                model.updateInput(value, at: index)
            }
            XCTAssertEqual(model.resultText, result, mode.rawValue)
            XCTAssertEqual(model.snapshot?.inputs, CalculationExample.forMode(mode).inputs)
            guard let snapshot = model.snapshot else { XCTFail("Falta snapshot"); continue }
            model.selectMode(.percentOf)
            model.clear()
            model.restore(snapshot)
            XCTAssertEqual(model.snapshot?.inputs, snapshot.inputs)
            XCTAssertEqual(model.resultText, result)
            model.loadExample()
            XCTAssertEqual(model.resultText, result)
        }
    }

    func testSentenceContainsExactlyTheOrderedOperandsAndOneResult() {
        for mode in CalculationMode.allCases {
            let tokens = mode.sentenceLines.flatMap { $0 }
            XCTAssertFalse(mode.calculationDescription.isEmpty)
            XCTAssertEqual(tokens.compactMap(\.inputIndex), mode.presentationFieldIndices, mode.rawValue)
            XCTAssertEqual(tokens.filter { $0 == .result }.count, 1, mode.rawValue)
            XCTAssertEqual(tokens.last, .result, mode.rawValue)
            XCTAssertTrue(mode.sentenceLines.allSatisfy { !$0.isEmpty })
        }
    }
}
