import Foundation

/// Original, small examples for every calculation mode. Input values and
/// preview results use the same Decimal engine and the user's numeric format.
struct CalculationExample: Equatable {
    let mode: CalculationMode
    let inputs: [Decimal]
    let instruction: String
    let formula: String

    static func forMode(_ mode: CalculationMode) -> Self {
        switch mode {
        case .percentOf:
            .init(mode: mode, inputs: [250, 19], instruction: "Calcula el 19% de una cantidad de 250.", formula: "Cantidad × porcentaje ÷ 100")
        case .ratio:
            .init(mode: mode, inputs: [100_000, 90_000], instruction: "Averigua qué parte del total de 100.000 representan 90.000.", formula: "Cantidad parcial ÷ total × 100")
        case .total:
            .init(mode: mode, inputs: [75, 25], instruction: "Si 75 representa el 25%, descubre el total.", formula: "Cantidad parcial × 100 ÷ porcentaje")
        case .discount:
            .init(mode: mode, inputs: [400, 15], instruction: "Aplica un descuento del 15% a una cantidad de 400.", formula: "Cantidad × (100 − porcentaje) ÷ 100")
        case .increase:
            .init(mode: mode, inputs: [320, 25], instruction: "Aumenta una cantidad de 320 en un 25%.", formula: "Cantidad × (100 + porcentaje) ÷ 100")
        case .variation:
            .init(mode: mode, inputs: [200, 150], instruction: "Calcula cuánto varió una cantidad de 200 a 150.", formula: "(Cantidad final − inicial) ÷ inicial × 100")
        case .equivalence:
            .init(mode: mode, inputs: [120, 40, 60], instruction: "Si el 40% corresponde a 120, averigua cuánto corresponde al 60%.", formula: "Cantidad conocida × nuevo porcentaje ÷ porcentaje conocido")
        }
    }

    var result: CalculationResult? {
        try? PercentageCalculator.calculate(mode, inputs: inputs)
    }

    func formattedInputs(style: NumberStyle) -> [String] {
        inputs.map { DecimalDisplay.string($0, style: style, decimals: 38, grouped: false) }
    }

    // Format the input labels independently of display rounding.
    func displayInput(at index: Int, style: NumberStyle, grouped: Bool) -> String {
        let unit: CalculationUnit = mode.percentageFieldIndices.contains(index) ? .percent : .quantity
        return DecimalDisplay.result(inputs[index], unit: unit, style: style, decimals: 38, grouped: grouped)
    }

    func numericOperation(style: NumberStyle, grouped: Bool) -> String {
        let numbers = inputs.map { DecimalDisplay.string($0, style: style, decimals: 38, grouped: grouped) }
        let a = numbers[0], b = numbers[1]
        switch mode {
        case .percentOf: return "\(a) × \(b) ÷ 100"
        case .ratio: return "\(b) ÷ \(a) × 100"
        case .total: return "\(a) × 100 ÷ \(b)"
        case .discount: return "\(a) × (100 − \(b)) ÷ 100"
        case .increase: return "\(a) × (100 + \(b)) ÷ 100"
        case .variation: return "(\(b) − \(a)) ÷ \(a) × 100"
        case .equivalence: return "\(a) × \(numbers[2]) ÷ \(b)"
        }
    }

    // The compact prose uses the selected separators, even for the large coverage example.
    func displayInstruction(style: NumberStyle, grouped: Bool) -> String {
        guard mode == .ratio else { return instruction }
        return "Averigua qué parte del total de \(displayInput(at: 0, style: style, grouped: grouped)) representan \(displayInput(at: 1, style: style, grouped: grouped))."
    }
}
