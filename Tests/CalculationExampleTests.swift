import XCTest
@testable import Porcentajes

final class CalculationExampleTests: XCTestCase {
    @MainActor
    func testEveryExampleLoadsExactResultInBothFormats() {
        let expected: [CalculationMode: String] = [
            .percentOf: "47,5", .ratio: "90%", .total: "300",
            .discount: "340", .increase: "400", .variation: "-25%", .equivalence: "180"
        ]
        let model = CalculatorViewModel()
        for style in NumberStyle.allCases {
            model.applyPreferences(style: style, decimals: 2, grouping: true, haptics: false, quick: QuickPercentagesPolicy.defaults)
            for mode in CalculationMode.allCases {
                model.selectMode(mode)
                let example = CalculationExample.forMode(mode)
                XCTAssertEqual(example.inputs.count, mode.fieldLabels.count)
                model.loadExample()
                XCTAssertEqual(model.result, example.result, mode.rawValue)
                XCTAssertEqual(model.resultText, style == .international ? expected[mode]?.replacingOccurrences(of: ",", with: ".") : expected[mode])
                XCTAssertEqual(model.snapshot?.inputs, example.inputs)
                XCTAssertNil(model.errorMessage)
            }
        }
    }
}
