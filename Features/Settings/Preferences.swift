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

enum QuickPercentagesPolicy {
    static let defaults: [Decimal] = [5, 10, 15, 19, 20, 25, 30, 50, 70, 80, 90, 100]

    static func parse(_ text: String, style: NumberStyle) throws -> [Decimal] {
        let fields = text.split(separator: ";", omittingEmptySubsequences: false)
        guard (1...24).contains(fields.count) else { throw CalculationError.invalidInput }
        var results: [Decimal] = []
        for field in fields {
            let number = try DecimalInput.parse(String(field), style: style)
            if !results.contains(number) { results.append(number) }
        }
        return results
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
