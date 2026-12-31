import Foundation

/// A form sentence expressed as display tokens, without changing the canonical
/// operands used by the Decimal engine, history or App Intents.
enum CalculationSentenceToken: Equatable, Sendable {
    case text(String)
    case input(Int)
    case result

    var inputIndex: Int? {
        if case let .input(index) = self { return index }
        return nil
    }
}

extension CalculationMode {
    var calculationDescription: String {
        switch self {
        case .percentOf: "Calcula cuánto representa un porcentaje de una cantidad."
        case .total: "Si conoces una parte y su porcentaje, calcula el total."
        case .ratio: "Averigua qué porcentaje del total representa una cantidad."
        case .equivalence: "Si conoces una parte, calcula cuánto corresponde a otro porcentaje."
        case .discount: "Calcula el precio después de aplicar un descuento."
        case .increase: "Calcula la cantidad después de aplicar un aumento."
        case .variation: "Compara dos cantidades y calcula su variación porcentual."
        }
    }

    /// Logical lines that may wrap again on a small screen or with Dynamic Type.
    var sentenceLines: [[CalculationSentenceToken]] {
        switch self {
        case .percentOf:
            [[.text("El"), .input(1), .text("% de"), .input(0)],
             [.text("es"), .result]]
        case .total:
            [[.text("Si"), .input(1), .text("% equivale a"), .input(0)],
             [.text("el total es"), .result]]
        case .ratio:
            [[.text("Total:"), .input(0)],
             [.input(1), .text("representa"), .result]]
        case .equivalence:
            [[.text("Si"), .input(1), .text("% equivale a"), .input(0)],
             [.input(2), .text("% equivale a"), .result]]
        case .discount:
            [[.text("Precio inicial:"), .input(0)],
             [.text("Descuento:"), .input(1), .text("%")],
             [.text("Precio final:"), .result]]
        case .increase:
            [[.text("Cantidad inicial:"), .input(0)],
             [.text("Aumento:"), .input(1), .text("%")],
             [.text("Cantidad final:"), .result]]
        case .variation:
            [[.text("De"), .input(0), .text("a"), .input(1)],
             [.text("la variación es"), .result]]
        }
    }
}

extension CalculationSnapshot {
    func summary(style: NumberStyle, grouped: Bool) -> String {
        guard inputs.count == mode.fieldLabels.count else { return mode.title }
        let values = inputs.map { DecimalDisplay.full($0, unit: .quantity, style: style, grouped: grouped) }
        let a = values[0], b = values[1]
        switch mode {
        case .percentOf: return "\(b)% de \(a)"
        case .total: return "\(b)% equivale a \(a)"
        case .ratio: return "\(b) de \(a)"
        case .discount: return "\(a) con \(b)% de descuento"
        case .increase: return "\(a) con \(b)% de aumento"
        case .variation: return "De \(a) a \(b)"
        case .equivalence: return "Si \(b)% equivale a \(a), calcular el \(values[2])%"
        }
    }
}

/// Presentación, no aritmética: el valor completo se conserva en el resultado.
struct PresentedCalculationValue: Equatable, Sendable {
    let text: String
    let isRounded: Bool

    init(_ value: Decimal, unit: CalculationUnit, style: NumberStyle, decimals: Int, grouped: Bool) {
        text = DecimalDisplay.result(value, unit: unit, style: style, decimals: decimals, grouped: grouped)
        isRounded = text != DecimalDisplay.full(value, unit: unit, style: style, grouped: grouped)
    }

    var visible: String { isRounded ? "≈ " + text : text }
    var spoken: String { isRounded ? "Aproximadamente " + text : text }
}

extension CalculationSnapshot {
    /// Los signos del motor no cambian; explicar la convención junto al valor.
    var interpretationNote: String? {
        guard inputs.count == mode.fieldLabels.count else { return nil }
        switch mode {
        case .percentOf, .total, .ratio:
            let percentage = mode == .ratio ? result.value : inputs[1]
            guard percentage > 100 else { return nil }
            return "El porcentaje supera el 100%. El porcentaje restante es negativo e indica cuánto se excede el 100%."
        case .discount:
            return inputs[1] > 100 && result.value < 0
                ? "Un descuento superior al 100% puede producir un precio final negativo."
                : nil
        case .variation:
            return inputs[0] < 0
                ? "La variación divide por la cantidad inicial con su signo. Si la base es negativa, el signo del porcentaje puede ser distinto al del cambio de cantidad."
                : nil
        case .increase, .equivalence:
            return nil
        }
    }
}
