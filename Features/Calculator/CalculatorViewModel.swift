import Foundation
import Observation

@Observable
@MainActor
final class CalculatorViewModel {
    static let defaultQuickPercentages: [Decimal] = [5, 10, 15, 19, 20, 25, 30, 50, 70, 80, 90, 100]
    private(set) var mode: CalculationMode = .percentOf
    private(set) var inputs = ["", ""]
    private(set) var result: CalculationResult?
    private(set) var errorMessage: String?

    var numberStyle: NumberStyle = .chilean
    var decimalPlaces = 2
    var usesGrouping = true
    var hapticsEnabled = true
    var quickPercentages = CalculatorViewModel.defaultQuickPercentages

    var hasInput: Bool { inputs.contains { !$0.isEmpty } }

    func selectMode(_ selected: CalculationMode) {
        guard selected != mode else { return }
        mode = selected
        clear()
    }

    func input(at index: Int) -> String {
        inputs.indices.contains(index) ? inputs[index] : ""
    }

    func updateInput(_ text: String, at index: Int) {
        guard inputs.indices.contains(index) else { return }
        inputs[index] = text
        recalculate()
    }

    func useQuickPercentage(_ percent: Decimal, focusedIndex: Int?) {
        let indices = mode.percentageFieldIndices
        guard let index = focusedIndex.flatMap({ indices.contains($0) ? $0 : nil }) ?? indices.last else { return }
        updateInput(DecimalDisplay.string(percent, style: numberStyle, decimals: 38, grouped: false), at: index)
    }

    func insertDecimal(at index: Int) {
        var text = input(at: index)
        let separator = numberStyle.decimalSeparator
        guard !text.contains(separator) else { return }
        if text.isEmpty || text == "-" { text += "0" }
        updateInput(text + String(separator), at: index)
    }

    func toggleSign(at index: Int) {
        let text = input(at: index)
        if text.first == "-" || text.first == "−" {
            updateInput(String(text.dropFirst()), at: index)
        } else {
            updateInput("-" + (text.first == "+" ? String(text.dropFirst()) : text), at: index)
        }
    }

    func clear() {
        inputs = Array(repeating: "", count: mode.fieldLabels.count)
        result = nil
        errorMessage = nil
    }

    func recalculate() {
        guard inputs.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            result = nil
            errorMessage = nil
            return
        }
        do {
            result = try PercentageCalculator.calculate(mode, text: inputs, style: numberStyle)
            errorMessage = nil
        } catch {
            result = nil
            errorMessage = error.localizedDescription
        }
    }

    func format(_ value: Decimal, unit: CalculationUnit) -> String {
        DecimalDisplay.result(value, unit: unit, style: numberStyle, decimals: decimalPlaces, grouped: usesGrouping)
    }

    var resultText: String? {
        result.map { format($0.value, unit: $0.unit) }
    }
}
