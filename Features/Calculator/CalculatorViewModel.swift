import Foundation
import Observation

@Observable
@MainActor
final class CalculatorViewModel {
    static let defaultQuickPercentages = QuickPercentagesPolicy.defaults
    private(set) var mode: CalculationMode = .percentOf
    private(set) var inputs = ["", ""]
    private(set) var snapshot: CalculationSnapshot?
    private(set) var representation: PercentageRepresentation?
    private var drafts: [CalculationMode: [String]] = [:]
    private var cleared: [String]?
    var canUndoClear: Bool { cleared != nil }
    var result: CalculationResult? { snapshot?.result }
    private(set) var errorMessage: String?

    var numberStyle: NumberStyle = .chilean
    var decimalPlaces = 2
    var usesGrouping = true
    var hapticsEnabled = true
    var quickPercentages = CalculatorViewModel.defaultQuickPercentages

    var hasInput: Bool { inputs.contains { !$0.isEmpty } }

    func selectMode(_ selected: CalculationMode) {
        guard selected != mode else { return }
        drafts[mode] = inputs
        mode = selected
        inputs = drafts.removeValue(forKey: mode) ?? Array(repeating: "", count: mode.fieldLabels.count)
        cleared = nil
        recalculate()
    }

    func input(at index: Int) -> String {
        inputs.indices.contains(index) ? inputs[index] : ""
    }

    func updateInput(_ text: String, at index: Int) {
        guard inputs.indices.contains(index) else { return }
        cleared = nil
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

    func loadExample() {
        cleared = nil
        inputs = CalculationExample.forMode(mode).formattedInputs(style: numberStyle)
        recalculate()
    }

    func clear() {
        cleared = hasInput ? inputs : nil
        inputs = Array(repeating: "", count: mode.fieldLabels.count)
        recalculate()
    }

    func undoClear() {
        guard let cleared else { return }
        inputs = cleared
        self.cleared = nil
        recalculate()
    }

    func adjacentField(_ index: Int?, offset: Int) -> Int? {
        let order = mode.presentationFieldIndices
        guard let index, let position = order.firstIndex(of: index),
              order.indices.contains(position + offset) else { return nil }
        return order[position + offset]
    }

    // Offer both readings in the active format. Never change a pasted value silently.
    func alternative(at index: Int) -> (current: String, other: String)? {
        let text = input(at: index)
        let otherStyle: NumberStyle = numberStyle == .chilean ? .international : .chilean
        guard text.contains(".") || text.contains(","),
              let current = try? DecimalInput.parse(text, style: numberStyle),
              let other = try? DecimalInput.parse(text, style: otherStyle), current != other else { return nil }
        return (DecimalDisplay.full(current, unit: .quantity, style: numberStyle, grouped: false),
                DecimalDisplay.full(other, unit: .quantity, style: numberStyle, grouped: false))
    }

    func recalculate() {
        snapshot = nil
        representation = nil
        errorMessage = nil
        var values: [Decimal] = []
        for (index, input) in inputs.enumerated() {
            let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !["", "+", "-", "−"].contains(text) else { return }
            do {
                values.append(try DecimalInput.parse(text, style: numberStyle))
            } catch {
                if text.last == numberStyle.decimalSeparator,
                   !text.dropLast().contains(numberStyle.decimalSeparator),
                   (try? DecimalInput.parse(text + "0", style: numberStyle)) != nil { return }
                errorMessage = mode.presentationFieldLabel(at: index) + ": " + error.localizedDescription
                return
            }
        }
        do {
            let result = try PercentageCalculator.calculate(mode, inputs: values)
            snapshot = .init(mode: mode, inputs: values, result: result)
            representation = PercentageRepresentation.make(mode: mode, inputs: values, result: result)
        } catch CalculationError.divisionByZero {
            let divisor = mode == .total || mode == .equivalence ? 1 : 0
            errorMessage = mode.presentationFieldLabel(at: divisor) + ": el valor debe ser distinto de cero."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func format(_ value: Decimal, unit: CalculationUnit) -> String {
        DecimalDisplay.result(value, unit: unit, style: numberStyle, decimals: decimalPlaces, grouped: usesGrouping)
    }

    var resultText: String? {
        result.map { format($0.value, unit: $0.unit) }
    }

    var fullResultText: String? {
        result.map { DecimalDisplay.full($0.value, unit: $0.unit, style: numberStyle, grouped: usesGrouping) }
    }

    var isRounded: Bool { resultText != fullResultText }

    func restore(_ snapshot: CalculationSnapshot) {
        guard snapshot.inputs.count == snapshot.mode.fieldLabels.count else { return }
        if mode != snapshot.mode { drafts[mode] = inputs }
        cleared = nil
        mode = snapshot.mode
        drafts.removeValue(forKey: mode)
        inputs = snapshot.inputs.map { DecimalDisplay.string($0, style: numberStyle, decimals: 38, grouped: false) }
        recalculate()
    }

    func applyPreferences(style: NumberStyle, decimals: Int, grouping: Bool,
                          haptics: Bool, quick: [Decimal]) {
        if style != numberStyle {
            // Convert valid numeric values; never reinterpret the old separators.
            func convert(_ fields: [String]) -> [String] {
                fields.map { input in
                    if let value = try? DecimalInput.parse(input, style: numberStyle) {
                        return DecimalDisplay.full(value, unit: .quantity, style: style, grouped: false)
                    }
                    // Preserve unfinished drafts, including a trailing separator.
                    return String(input.map { $0 == "." ? "," : ($0 == "," ? "." : $0) })
                }
            }
            inputs = convert(inputs)
            drafts = drafts.mapValues(convert)
            cleared = cleared.map(convert)
            numberStyle = style
            recalculate()
        }
        decimalPlaces = min(max(decimals, 0), 12)
        usesGrouping = grouping
        hapticsEnabled = haptics
        quickPercentages = quick
    }

}
