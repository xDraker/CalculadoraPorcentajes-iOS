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

    /// Presentation only: follow the sequence of the seven reference calculators.
    /// The canonical cases, input indices and persisted snapshots stay unchanged.
    static let presentationOrder: [CalculationMode] = [
        .percentOf, .total, .ratio, .equivalence, .discount, .increase, .variation
    ]

    var presentationFieldIndices: [Int] {
        switch self {
        case .percentOf, .total: [1, 0]
        case .equivalence: [1, 0, 2]
        case .ratio, .discount, .increase, .variation: [0, 1]
        }
    }

    func presentationFieldLabel(at index: Int) -> String {
        switch (self, index) {
        case (.percentOf, 0): "Cantidad de referencia"
        case (.total, 1): "Porcentaje conocido (%)"
        case (.discount, 0), (.increase, 0): "Cantidad inicial"
        case (.discount, 1): "Descuento (%)"
        case (.increase, 1): "Aumento (%)"
        default: fieldLabels[index]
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
        guard inputs.allSatisfy(\.isFinite) else { throw CalculationError.invalidInput }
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

/// A rational decimal terminates exactly iff the reduced denominator has no
/// prime factors other than 2 and 5. Work on base-ten digit arrays, not Double
/// or a rounded Decimal quotient, to catch silent repeating-decimal rounding.
private enum DecimalDivisionExactness {
    static func terminates(_ numerator: Decimal, _ denominator: Decimal) -> Bool {
        if numerator == 0 { return true }
        var divisor = digits(denominator)
        guard !divisor.isEmpty else { return false }
        for factor in [2, 5] {
            while true {
                let (quotient, remainder) = divide(divisor, by: factor)
                if remainder != 0 { break }
                divisor = quotient
            }
        }
        if divisor == [1] { return true }

        // Long division, keeping only the remainder (at most one denominator).
        var remainder: [Int] = []
        for digit in digits(numerator) {
            remainder = trim(remainder + [digit])
            while greaterOrEqual(remainder, divisor) {
                remainder = subtract(remainder, divisor)
            }
        }
        return remainder.isEmpty
    }

    private static func digits(_ value: Decimal) -> [Int] {
        var magnitude = value.magnitude
        let text = NSDecimalString(&magnitude, Locale(identifier: "en_US_POSIX"))
        let mantissa = text.lowercased().split(separator: "e").first ?? ""
        var result = trim(mantissa.compactMap(\.wholeNumberValue))
        // Factors of ten do not change divisibility by a number coprime to ten.
        while result.last == 0 { result.removeLast() }
        return result
    }

    private static func trim(_ digits: [Int]) -> [Int] { Array(digits.drop(while: { $0 == 0 })) }

    private static func divide(_ digits: [Int], by factor: Int) -> ([Int], Int) {
        var remainder = 0
        var quotient: [Int] = []
        for digit in digits {
            let next = remainder * 10 + digit
            quotient.append(next / factor)
            remainder = next % factor
        }
        return (trim(quotient), remainder)
    }

    private static func greaterOrEqual(_ lhs: [Int], _ rhs: [Int]) -> Bool {
        if lhs.count != rhs.count { return lhs.count > rhs.count }
        return !lhs.lexicographicallyPrecedes(rhs)
    }

    private static func subtract(_ lhs: [Int], _ rhs: [Int]) -> [Int] {
        var result = lhs
        var borrow = 0
        var right = rhs.count - 1
        for index in result.indices.reversed() {
            var value = result[index] - borrow - (right >= 0 ? rhs[right] : 0)
            if value < 0 { value += 10; borrow = 1 } else { borrow = 0 }
            result[index] = value
            right -= 1
        }
        return trim(result)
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
        guard number.isFinite, number != 0 else { return nil }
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
        if (operation == .multiply || operation == .divide),
           let left = orderOfMagnitude(a), let right = orderOfMagnitude(b) {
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

        guard value.isFinite else { throw CalculationError.arithmetic }
        // Prove repeating ratios cannot be exact even if a rounded round-trip
        // happens to reproduce the original on the current Foundation runtime.
        if operation == .divide && !approximate {
            if !DecimalDivisionExactness.terminates(a, b) { approximate = true }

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
