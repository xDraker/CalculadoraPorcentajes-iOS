import Foundation

/// Percentage magnitudes are expressed as 90, not 0.9 for 90%.
enum CalculationMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case percentOf, ratio, total, discount, increase, variation, equivalence

    var id: String { rawValue }

    var title: String {
        switch self {
        case .percentOf: "Porcentaje de una cantidad"
        case .ratio: "Qué porcentaje representa"
        case .total: "Cantidad total"
        case .discount: "Descuento"
        case .increase: "Aumento"
        case .variation: "Variación porcentual"
        case .equivalence: "Equivalencia porcentual"
        }
    }

    var fieldLabels: [String] {
        switch self {
        case .percentOf, .discount, .increase: ["Cantidad", "Porcentaje (%)"]
        case .ratio: ["Total", "Cantidad parcial"]
        case .total: ["Cantidad parcial", "Porcentaje (%)"]
        case .variation: ["Cantidad inicial", "Cantidad final"]
        case .equivalence: ["Cantidad conocida", "Porcentaje conocido (%)", "Nuevo porcentaje (%)"]
        }
    }

    var percentageFieldIndices: [Int] {
        switch self {
        case .percentOf, .total, .discount, .increase: [1]
        case .equivalence: [1, 2]
        case .ratio, .variation: []
        }
    }
}

enum CalculationUnit: String, Codable, Sendable {
    case quantity, percent
}

struct CalculationDetail: Equatable, Codable, Sendable {
    let label: String
    let value: Decimal
    let unit: CalculationUnit
}

struct CalculationResult: Equatable, Codable, Sendable {
    let value: Decimal
    let unit: CalculationUnit
    let details: [CalculationDetail]
    /// Only display a 0–100 progress bar for a percentage in that interval.
    let visualPercentage: Decimal?
    /// True when Foundation reports precision loss or a rounded calculation is detected.
    let isApproximate: Bool
}

enum CalculationError: Error, LocalizedError, Equatable, Sendable {
    case emptyField, invalidInput, tooManyDigits, invalidArity, divisionByZero, overflow, underflow, arithmetic

    var errorDescription: String? {
        switch self {
        case .emptyField: "Completa todos los campos."
        case .invalidInput: "Ingresa un número válido."
        case .tooManyDigits: "El número supera la precisión admitida (38 cifras significativas)."
        case .invalidArity: "La cantidad de campos no es válida."
        case .divisionByZero: "No es posible dividir por cero."
        case .overflow: "El resultado es demasiado grande."
        case .underflow: "El resultado es demasiado pequeño para representarlo."
        case .arithmetic: "No fue posible calcular un resultado válido."
        }
    }
}

struct PercentageCalculator {
    static func calculate(_ mode: CalculationMode, inputs: [Decimal]) throws -> CalculationResult {
        guard inputs.count == mode.fieldLabels.count else { throw CalculationError.invalidArity }
        guard inputs.allSatisfy({ !$0.isNaN }) else { throw CalculationError.invalidInput }
        var math = CheckedDecimal()
        let a = inputs[0], b = inputs[1]
        let hundred = Decimal(100)
        let result: Decimal
        let unit: CalculationUnit
        let details: [CalculationDetail]
        let progress: Decimal?

        func quantity(_ label: String, _ value: Decimal) -> CalculationDetail {
            .init(label: label, value: value, unit: .quantity)
        }
        func percent(_ label: String, _ value: Decimal) -> CalculationDetail {
            .init(label: label, value: value, unit: .percent)
        }

        switch mode {
        case .percentOf:
            result = try math.multiplyDivide(a, b, hundred)
            unit = .quantity
            details = [quantity("Restante", try math.subtract(a, result)),
                       percent("Porcentaje restante", try math.subtract(hundred, b))]
            progress = b
        case .ratio:
            result = try math.multiplyDivide(b, hundred, a)
            unit = .percent
            details = [quantity("Restante", try math.subtract(a, b)),
                       percent("Porcentaje restante", try math.subtract(hundred, result))]
            progress = result
        case .total:
            result = try math.multiplyDivide(a, hundred, b)
            unit = .quantity
            details = [quantity("Restante", try math.subtract(result, a)),
                       percent("Porcentaje restante", try math.subtract(hundred, b))]
            progress = b
        case .discount:
            let amount = try math.multiplyDivide(a, b, hundred)
            result = try math.subtract(a, amount)
            unit = .quantity
            details = [quantity("Descuento", amount)]
            progress = try math.subtract(hundred, b)
        case .increase:
            let amount = try math.multiplyDivide(a, b, hundred)
            result = try math.add(a, amount)
            unit = .quantity
            details = [quantity("Aumento", amount)]
            progress = nil
        case .variation:
            let change = try math.subtract(b, a)
            result = try math.multiplyDivide(change, hundred, a)
            unit = .percent
            details = [quantity("Diferencia", change)]
            progress = nil
        case .equivalence:
            result = try math.multiplyDivide(a, inputs[2], b)
            unit = .quantity
            details = []
            progress = inputs[2]
        }
        return .init(value: result, unit: unit, details: details,
                     visualPercentage: progress.flatMap { (Decimal.zero...hundred).contains($0) ? $0 : nil },
                     isApproximate: math.approximate)
    }

    static func calculate(_ mode: CalculationMode, text: [String], style: NumberStyle = .chilean) throws -> CalculationResult {
        try calculate(mode, inputs: text.map { try DecimalInput.parse($0, style: style) })
    }
}

/// Checked Foundation arithmetic; no binary floating-point conversion.
private struct CheckedDecimal {
    var approximate = false

    private enum Operation: Equatable { case add, subtract, multiply, divide }

    /// Decimal stores a signed mantissa and an exponent in -128...127.
    /// Guard clearly unrepresentable orders before the Foundation operation;
    /// some runtimes return a nonzero value rather than reporting underflow
    /// when an intermediate exponent is far below range.
    private func orderOfMagnitude(_ number: Decimal) -> Int? {
        guard !number.isNaN, number != 0 else { return nil }
        var magnitude = number.magnitude
        let string = NSDecimalString(&magnitude, Locale(identifier: "en_US_POSIX"))
        let parts = string.lowercased().split(separator: "e")
        let exponent = parts.count == 2 ? Int(parts[1]) ?? 0 : 0
        let mantissa = parts[0].split(separator: ".", omittingEmptySubsequences: false)
        let digits = mantissa.joined()
        guard let first = digits.firstIndex(where: { $0 != "0" }) else { return nil }
        return mantissa[0].count - digits.distance(from: digits.startIndex, to: first) - 1 + exponent
    }

    private mutating func perform(_ operation: Operation, _ a: Decimal, _ b: Decimal) throws -> Decimal {
        if let left = orderOfMagnitude(a), let right = orderOfMagnitude(b) {
            if operation == .multiply {
                if left + right + 1 < -128 { throw CalculationError.underflow }
                if left + right > 165 { throw CalculationError.overflow }
            } else if operation == .divide {
                if left - right < -128 { throw CalculationError.underflow }
                if left - right - 1 > 165 { throw CalculationError.overflow }
            }
        }
        var lhs = a, rhs = b, value = Decimal.zero
        let error: NSDecimalNumber.CalculationError
        switch operation {
        case .add: error = NSDecimalAdd(&value, &lhs, &rhs, .plain)
        case .subtract: error = NSDecimalSubtract(&value, &lhs, &rhs, .plain)
        case .multiply: error = NSDecimalMultiply(&value, &lhs, &rhs, .plain)
        case .divide:
            guard b != 0 else { throw CalculationError.divisionByZero }
            error = NSDecimalDivide(&value, &lhs, &rhs, .plain)
        }

        switch error {
        case .noError: break
        case .lossOfPrecision: approximate = true
        case .overflow: throw CalculationError.overflow
        case .underflow: throw CalculationError.underflow
        case .divideByZero: throw CalculationError.divisionByZero
        @unknown default: throw CalculationError.arithmetic
        }

        guard !value.isNaN else { throw CalculationError.arithmetic }
        // Some Foundation versions round repeating division without reporting
        // lossOfPrecision. A round-trip can detect additional losses.
        if operation == .divide {
            var quotient = value, denominator = b, reconstructed = Decimal.zero
            if NSDecimalMultiply(&reconstructed, &quotient, &denominator, .plain) != .noError || reconstructed != a {
                approximate = true
            }
        }
        if (operation == .multiply || operation == .divide), a != 0, b != 0, value == 0 {
            throw CalculationError.underflow
        }
        return value
    }

    mutating func add(_ a: Decimal, _ b: Decimal) throws -> Decimal { try perform(.add, a, b) }
    mutating func subtract(_ a: Decimal, _ b: Decimal) throws -> Decimal { try perform(.subtract, a, b) }

    /// Prefer multiplication first to avoid premature rounding. If an intermediate
    /// cannot fit Decimal, try regrouping without silently swallowing a final error.
    mutating func multiplyDivide(_ a: Decimal, _ b: Decimal, _ c: Decimal) throws -> Decimal {
        guard c != 0 else { throw CalculationError.divisionByZero }
        if a == 0 || b == 0 { return .zero }
        let original = self
        do {
            let product = try perform(.multiply, a, b)
            return try perform(.divide, product, c)
        } catch let error as CalculationError where error == .overflow || error == .underflow {
            self = original
            do {
                let ratio = try perform(.divide, a, c)
                return try perform(.multiply, ratio, b)
            } catch let alternate as CalculationError where alternate == .overflow || alternate == .underflow {
                self = original
                let ratio = try perform(.divide, b, c)
                return try perform(.multiply, ratio, a)
            }
        }
    }
}
