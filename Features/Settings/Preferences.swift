import Foundation
import SwiftUI

enum Appearance: String, CaseIterable, Identifiable {
    case automatic, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .automatic: "Automática"
        case .light: "Clara"
        case .dark: "Oscura"
        }
    }
    var scheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum QuickPercentagesIssue: LocalizedError, Equatable, Sendable {
    case count
    case invalidValue(position: Int, reason: CalculationError)

    var errorDescription: String? {
        switch self {
        case .count:
            return "Ingresa entre 1 y 24 números, separados por punto y coma."
        case let .invalidValue(position, reason):
            if reason == .emptyField { return "El valor \(position) está vacío." }
            return "Valor \(position): " + reason.localizedDescription
        }
    }
}

enum QuickPercentagesPolicy {
    static let defaults: [Decimal] = [5, 10, 15, 19, 20, 25, 30, 50, 70, 80, 90, 100]

    static func parse(_ text: String, style: NumberStyle) throws -> [Decimal] {
        let fields = text.split(separator: ";", omittingEmptySubsequences: false)
        guard (1...24).contains(fields.count) else { throw QuickPercentagesIssue.count }
        var results: [Decimal] = []
        for (index, field) in fields.enumerated() {
            do {
                let number = try DecimalInput.parse(String(field), style: style)
                if !results.contains(number) { results.append(number) }
            } catch let reason as CalculationError {
                throw QuickPercentagesIssue.invalidValue(position: index + 1, reason: reason)
            }
        }
        return results
    }

    /// Intercambia los separadores sin descartar tokens incompletos o inválidos.
    /// Volver al formato anterior recupera el texto literal del borrador.
    static func reformatDraft(_ text: String, from oldStyle: NumberStyle, to newStyle: NumberStyle) -> String {
        guard oldStyle != newStyle else { return text }
        return String(text.map { character in
            if character == oldStyle.decimalSeparator { return newStyle.decimalSeparator }
            if character == oldStyle.groupingSeparator { return newStyle.groupingSeparator }
            return character
        })
    }

    static func encode(_ percentages: [Decimal]) -> Data {
        (try? JSONEncoder().encode(percentages)) ?? Data()
    }

    static func decode(_ data: Data) -> [Decimal] {
        guard let values = try? JSONDecoder().decode([Decimal].self, from: data),
              (1...24).contains(values.count), values.allSatisfy({ !$0.isNaN }),
              Set(values).count == values.count else { return defaults }
        return values
    }

    static func text(_ values: [Decimal], style: NumberStyle) -> String {
        values.map { DecimalDisplay.string($0, style: style, decimals: 38, grouped: false) }.joined(separator: "; ")
    }
}
