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
        case .percentOf: "Calcular el porcentaje de una cantidad dada."
        case .total: "Encontrar el total a partir de una parte porcentual conocida."
        case .ratio: "Determinar qué parte de un total representa una cantidad."
        case .equivalence: "Si conoces una parte, calcula cuánto corresponde a otro porcentaje."
        case .discount: "Obtener el precio final después de un descuento."
        case .increase: "Obtener la cantidad final después de un aumento."
        case .variation: "Medir el cambio porcentual entre dos cantidades."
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
