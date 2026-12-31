import Foundation

enum NumberStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case chilean, international
    var id: String { rawValue }
    var title: String { self == .chilean ? "Chileno: 1.234,56" : "Internacional: 1,234.56" }
    var locale: Locale { Locale(identifier: self == .chilean ? "es_CL" : "en_US") }
    var decimalSeparator: Character { self == .chilean ? "," : "." }
    var groupingSeparator: Character { self == .chilean ? "." : "," }
}

/// Strict locale-aware input. Decimal(string:) alone accepts trailing junk
/// and can round silently; validate the entire input before converting.
enum DecimalInput {
    static func parse(_ text: String, style: NumberStyle = .chilean) throws -> Decimal {
        var input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw CalculationError.emptyField }
        guard input.utf8.count <= 256 else { throw CalculationError.tooManyDigits }
        var negative = false
        if let first = input.first, first == "-" || first == "−" || first == "+" {
            negative = first != "+"
            input.removeFirst()
        }
        let pieces = input.split(separator: style.decimalSeparator, omittingEmptySubsequences: false)
        guard !pieces.isEmpty, pieces.count <= 2 else { throw CalculationError.invalidInput }
        let integerPart = String(pieces[0])
        let fractionalPart = pieces.count == 2 ? String(pieces[1]) : ""
        if pieces.count == 2 && fractionalPart.isEmpty { throw CalculationError.invalidInput }
        func digits(_ s: String) -> Bool {
            !s.isEmpty && s.utf8.allSatisfy { (48...57).contains($0) }
        }
        let groups = integerPart.split(separator: style.groupingSeparator, omittingEmptySubsequences: false).map(String.init)
        guard groups.count <= 1 || (digits(groups[0]) && (1...3).contains(groups[0].count)
            && groups.dropFirst().allSatisfy { $0.count == 3 && digits($0) }) else {
            throw CalculationError.invalidInput
        }
        let integer = groups.joined()
        guard (integer.isEmpty || digits(integer)), (fractionalPart.isEmpty || digits(fractionalPart)),
              !(integer.isEmpty && fractionalPart.isEmpty) else { throw CalculationError.invalidInput }
        let significant = (integer + fractionalPart).drop(while: { $0 == "0" })
        // Conservatively bound plain input to Decimal's precision; no scientific notation.
        guard significant.count <= 38, fractionalPart.count <= 38,
              integer.drop(while: { $0 == "0" }).count <= 38 else { throw CalculationError.tooManyDigits }
        let canonical = (negative ? "-" : "") + (integer.isEmpty ? "0" : integer)
            + (fractionalPart.isEmpty ? "" : "." + fractionalPart)
        guard let number = Decimal(string: canonical, locale: Locale(identifier: "en_US_POSIX")), !number.isNaN else {
            throw CalculationError.invalidInput
        }
        return number
    }
}

enum DecimalDisplay {
    static func string(_ value: Decimal, style: NumberStyle = .chilean, decimals: Int = 2,
                       grouped: Bool = true) -> String {
        guard !value.isNaN else { return "—" }
        // Round only for presentation, and preserve the Decimal mantissa as text.
        var original = value, rounded = Decimal.zero
        NSDecimalRound(&rounded, &original, min(max(decimals, 0), 38), .plain)
        guard rounded.isFinite else { return "—" }
        // Never turn a nonzero amount into an apparent exact zero.
        if rounded == 0 { rounded = value }
        return render(rounded, style: style, grouped: grouped)
    }

    static func full(_ value: Decimal, unit: CalculationUnit, style: NumberStyle, grouped: Bool) -> String {
        render(value, style: style, grouped: grouped) + (unit == .percent ? "%" : "")
    }

    private static func render(_ value: Decimal, style: NumberStyle, grouped: Bool) -> String {
        guard value.isFinite else { return "—" }
        if value == 0 { return "0" }
        var rounded = value
        let canonical = NSDecimalString(&rounded, Locale(identifier: "en_US_POSIX"))
        let negative = canonical.hasPrefix("-")
        let magnitude = negative ? String(canonical.dropFirst()) : canonical
        let exponentParts = magnitude.lowercased().split(separator: "e", omittingEmptySubsequences: false)
        guard exponentParts.count == 1 || exponentParts.count == 2 else { return "—" }
        let mantissa = String(exponentParts[0]).split(separator: ".", omittingEmptySubsequences: false)
        guard mantissa.count == 1 || mantissa.count == 2 else { return "—" }
        let exponent = exponentParts.count == 2 ? Int(exponentParts[1]) : 0
        guard let exponent, (-200...200).contains(exponent) else { return "—" }
        let digits = mantissa.joined()
        guard !digits.isEmpty, digits.utf8.allSatisfy({ (48...57).contains($0) }) else { return "—" }
        let point = mantissa[0].count + exponent
        var integer: String
        var fraction: String
        if point <= 0 {
            integer = "0"; fraction = String(repeating: "0", count: -point) + digits
        } else if point >= digits.count {
            integer = digits + String(repeating: "0", count: point - digits.count); fraction = ""
        } else {
            integer = String(digits.prefix(point)); fraction = String(digits.dropFirst(point))
        }
        while fraction.last == "0" { fraction.removeLast() }
        if grouped {
            let reversed = integer.reversed().enumerated().flatMap { index, digit -> [Character] in
                index > 0 && index % 3 == 0 ? [style.groupingSeparator, digit] : [digit]
            }
            integer = String(reversed.reversed())
        }
        return (negative ? "-" : "") + integer + (fraction.isEmpty ? "" : String(style.decimalSeparator) + fraction)
    }

    static func result(_ value: Decimal, unit: CalculationUnit, style: NumberStyle = .chilean,
                       decimals: Int = 2, grouped: Bool = true) -> String {
        string(value, style: style, decimals: decimals, grouped: grouped) + (unit == .percent ? "%" : "")
    }
}
