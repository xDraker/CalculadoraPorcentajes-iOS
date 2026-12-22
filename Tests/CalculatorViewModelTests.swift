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
}
