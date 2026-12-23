import Foundation

/// A nonnegative quantity and its reference, shown on a truthful shared scale.
/// Calculations remain Decimal; Double fractions are used only for drawing.
struct PercentageRepresentation: Equatable {
    let reference: Decimal
    let amount: Decimal
    let percentOfReference: Decimal
    let referenceLabel: String
    let amountLabel: String

    var maximum: Decimal { max(reference, amount) }
    var fillFraction: Double {
        NSDecimalNumber(decimal: amount).doubleValue / NSDecimalNumber(decimal: maximum).doubleValue
    }
    var referenceFraction: Double {
        NSDecimalNumber(decimal: reference).doubleValue / NSDecimalNumber(decimal: maximum).doubleValue
    }

    static func make(mode: CalculationMode, inputs: [Decimal], result: CalculationResult) -> Self? {
        guard inputs.count == mode.fieldLabels.count else { return nil }
        let reference: Decimal, amount: Decimal
        let referenceLabel: String, amountLabel: String
        switch mode {
        case .percentOf:
            reference = inputs[0]; amount = result.value
            referenceLabel = "Total"; amountLabel = "Parte calculada"
        case .ratio:
            reference = inputs[0]; amount = inputs[1]
            referenceLabel = "Total"; amountLabel = "Cantidad parcial"
        case .total:
            reference = result.value; amount = inputs[0]
            referenceLabel = "Total"; amountLabel = "Cantidad parcial"
        case .discount, .increase:
            reference = inputs[0]; amount = result.value
            referenceLabel = "Cantidad inicial"; amountLabel = "Cantidad final"
        case .variation:
            reference = inputs[0]; amount = inputs[1]
            referenceLabel = "Cantidad inicial"; amountLabel = "Cantidad final"
        case .equivalence:
            guard inputs[1] > 0, let total = try? PercentageCalculator.calculate(.total, inputs: [inputs[0], inputs[1]]) else { return nil }
            reference = total.value; amount = result.value
            referenceLabel = "Total equivalente"; amountLabel = "Cantidad equivalente"
        }
        guard reference.isFinite, amount.isFinite, reference > 0, amount >= 0,
              let ratio = try? PercentageCalculator.calculate(.ratio, inputs: [reference, amount]) else { return nil }
        // For signs or zero references a 0-based positive bar would be misleading.
        return .init(reference: reference, amount: amount, percentOfReference: ratio.value,
                     referenceLabel: referenceLabel, amountLabel: amountLabel)
    }
}
