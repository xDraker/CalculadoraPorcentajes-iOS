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
    // Confirmation is tied to the exact field contents and travels with a draft.
    // An edit to a field invalidates only that field's accepted interpretation.
    private struct Draft {
        var inputs: [String]
        var confirmed: Set<Int>
    }

    private var confirmed: Set<Int> = []
    private var drafts: [CalculationMode: Draft] = [:]
    private var cleared: Draft?
    private var pendingReadings: [Int: InputReading] = [:]

    struct InputReading {
        let current: String?
        let other: String
    }

    var hasPendingConfirmation: Bool { !pendingReadings.isEmpty }
    private var currentDraft: Draft { Draft(inputs: inputs, confirmed: confirmed) }

    private func useDraft(_ draft: Draft) {
        inputs = draft.inputs
        confirmed = draft.confirmed
    }
    var canUndoClear: Bool { cleared != nil }
    var result: CalculationResult? { snapshot?.result }
    private(set) var errorMessage: String?

    private(set) var numberStyle: NumberStyle = .chilean
    var decimalPlaces = 2
    var usesGrouping = true
    var hapticsEnabled = true
    var quickPercentages = CalculatorViewModel.defaultQuickPercentages

    var hasInput: Bool { inputs.contains { !$0.isEmpty } }

    func selectMode(_ selected: CalculationMode) {
        guard selected != mode else { return }
        drafts[mode] = currentDraft
        mode = selected
        useDraft(drafts.removeValue(forKey: mode) ??
                 Draft(inputs: Array(repeating: "", count: mode.fieldLabels.count), confirmed: []))
        cleared = nil
        recalculate()
    }

    func input(at index: Int) -> String {
        inputs.indices.contains(index) ? inputs[index] : ""
    }

    func updateInput(_ text: String, at index: Int) {
        guard inputs.indices.contains(index), inputs[index] != text else { return }
        cleared = nil
        inputs[index] = text
        confirmed.remove(index)
        recalculate()
    }

    func useQuickPercentage(_ percent: Decimal, focusedIndex: Int?) {
        let indices = mode.percentageFieldIndices
        guard let index = focusedIndex.flatMap({ indices.contains($0) ? $0 : nil }) ?? indices.last else { return }
        useKnownValue(DecimalDisplay.full(percent, unit: .quantity, style: numberStyle, grouped: false), at: index)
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
        let changed = (text.first == "-" || text.first == "−")
            ? String(text.dropFirst())
            : "-" + (text.first == "+" ? String(text.dropFirst()) : text)
        if confirmed.contains(index) {
            // The sign control does not change the accepted separator convention.
            useKnownValue(changed, at: index)
        } else {
            updateInput(changed, at: index)
        }
    }

    func loadExample() {
        cleared = nil
        inputs = CalculationExample.forMode(mode).formattedInputs(style: numberStyle)
        confirmed = Set(inputs.indices)
        recalculate()
    }

    func clear() {
        cleared = hasInput ? currentDraft : nil
        inputs = Array(repeating: "", count: mode.fieldLabels.count)
        confirmed = []
        recalculate()
    }

    func undoClear() {
        guard let cleared else { return }
        useDraft(cleared)
        self.cleared = nil
        recalculate()
    }

    func adjacentField(_ index: Int?, offset: Int) -> Int? {
        let order = mode.presentationFieldIndices
        guard let index, let position = order.firstIndex(of: index),
              order.indices.contains(position + offset) else { return nil }
        return order[position + offset]
    }

    // Read a pending interpretation without reparsing on every view refresh.
    func alternative(at index: Int) -> InputReading? { pendingReadings[index] }

    func resolveInput(at index: Int, useOther: Bool) {
        guard let reading = pendingReadings[index],
              let value = useOther ? reading.other : reading.current else { return }
        // Canonicalize to the active decimal convention, without grouping.
        // A three-digit decimal may still look ambiguous; the confirmation
        // records the user's choice, not just the appearance of the new string.
        useKnownValue(value, at: index)
    }

    private func useKnownValue(_ text: String, at index: Int) {
        guard inputs.indices.contains(index) else { return }
        cleared = nil
        inputs[index] = text
        confirmed.insert(index)
        recalculate()
    }

    func recalculate() {
        snapshot = nil
        representation = nil
        errorMessage = nil
        pendingReadings = [:]
        var values: [Decimal] = []
        let otherStyle: NumberStyle = numberStyle == .chilean ? .international : .chilean
        for (index, input) in inputs.enumerated() {
            let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !["", "+", "-", "−"].contains(text) else { continue }
            let current = Result { try DecimalInput.parse(text, style: numberStyle) }
            let decoded = try? current.get()
            // No need to parse integers in the other convention. Also avoid
            // revisiting programmatic or explicitly confirmed decimal values.
            if !confirmed.contains(index), text.contains(".") || text.contains(","),
               let other = try? DecimalInput.parse(text, style: otherStyle), decoded != other {
                pendingReadings[index] = InputReading(
                    current: decoded.map { DecimalDisplay.full($0, unit: .quantity, style: numberStyle, grouped: false) },
                    other: DecimalDisplay.full(other, unit: .quantity, style: numberStyle, grouped: false))
                continue
            }
            switch current {
            case .success(let value):
                values.append(value)
            case .failure(let error):
                // A separator alone at the end may still be under construction,
                // including when the physical/decimal keyboard uses another locale.
                let unfinished = [numberStyle, otherStyle].contains { style in
                    text.last == style.decimalSeparator &&
                    !text.dropLast().contains(style.decimalSeparator) &&
                    (try? DecimalInput.parse(text + "0", style: style)) != nil
                }
                if !unfinished, errorMessage == nil {
                    errorMessage = mode.presentationFieldLabel(at: index) + ": " + error.localizedDescription
                }
            }
        }
        guard !hasPendingConfirmation, values.count == inputs.count else { return }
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
        if mode != snapshot.mode { drafts[mode] = currentDraft }
        cleared = nil
        mode = snapshot.mode
        drafts.removeValue(forKey: mode)
        inputs = snapshot.inputs.map { DecimalDisplay.full($0, unit: .quantity, style: numberStyle, grouped: false) }
        confirmed = Set(inputs.indices)
        recalculate()
    }

    func applyPreferences(style: NumberStyle, decimals: Int, grouping: Bool,
                          haptics: Bool, quick: [Decimal]) {
        if style != numberStyle {
            // Convert only known magnitudes. Unresolved readings and incomplete
            // drafts retain their two possible interpretations (or invalidity)
            // by translating separator roles, not choosing a value for the user.
            func convert(_ draft: Draft) -> Draft {
                var converted = draft
                let otherStyle: NumberStyle = numberStyle == .chilean ? .international : .chilean
                for (index, input) in draft.inputs.enumerated() {
                    let foreign = try? DecimalInput.parse(input, style: otherStyle)
                    if let value = try? DecimalInput.parse(input, style: numberStyle),
                       draft.confirmed.contains(index) || foreign == nil || foreign == value {
                        converted.inputs[index] = DecimalDisplay.full(value, unit: .quantity, style: style, grouped: false)
                        converted.confirmed.insert(index)
                    } else {
                        converted.inputs[index] = String(input.map { $0 == "." ? "," : ($0 == "," ? "." : $0) })
                        converted.confirmed.remove(index)
                    }
                }
                return converted
            }
            useDraft(convert(currentDraft))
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
