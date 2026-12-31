import AppIntents
import Foundation

enum ShortcutMode: String, AppEnum, CaseIterable {
    case percentOf, ratio, total, discount, increase, variation, equivalence

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Modalidad de cálculo" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [
            .percentOf: "Porcentaje de una cantidad",
            .ratio: "Qué porcentaje representa",
            .total: "Cantidad total",
            .discount: "Descuento",
            .increase: "Aumento",
            .variation: "Variación porcentual",
            .equivalence: "Equivalencia porcentual"
        ]
    }

    var calculationMode: CalculationMode {
        switch self {
        case .percentOf: .percentOf
        case .ratio: .ratio
        case .total: .total
        case .discount: .discount
        case .increase: .increase
        case .variation: .variation
        case .equivalence: .equivalence
        }
    }
}

struct ShortcutResponse: Equatable, Sendable {
    let primary: String
    let dialog: String
}

enum ShortcutCalculator {
    /// String parameters preserve user-defined Decimal precision; Shortcuts
    /// Number parameters may bridge through a binary floating-point value.
    static func calculate(mode: ShortcutMode, first: String, second: String, third: String? = nil,
                          style: NumberStyle = .chilean, decimals: Int = 2, grouped: Bool = true) throws -> ShortcutResponse {
        var fields = [first, second]
        if mode == .equivalence {
            guard let third, !third.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw CalculationError.emptyField
            }
            fields.append(third)
        }
        let result = try PercentageCalculator.calculate(mode.calculationMode, text: fields, style: style)
        let primary = DecimalDisplay.result(result.value, unit: result.unit, style: style, decimals: decimals, grouped: grouped)
        var parts = ["Resultado: " + primary]
        parts += result.details.map { detail in
            detail.label + ": " + DecimalDisplay.result(detail.value, unit: detail.unit, style: style,
                                                        decimals: decimals, grouped: grouped)
        }
        if result.isApproximate { parts.append("El cálculo es aproximado") }
        if primary != DecimalDisplay.full(result.value, unit: result.unit, style: style, grouped: grouped) {
            parts.append("El resultado se redondeó para mostrarlo")
        }
        return ShortcutResponse(primary: primary, dialog: parts.joined(separator: ". ") + ".")
    }
}

struct CalculatePercentageIntent: AppIntent {
    static var title: LocalizedStringResource { "Calcular porcentajes" }
    static var description: IntentDescription {
        IntentDescription("Calcula porcentajes sin abrir la aplicación. Usa texto numérico en el formato configurado; el tercer valor solo corresponde a equivalencias.")
    }
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Modalidad", default: .percentOf) var mode: ShortcutMode
    @Parameter(title: "Cantidad, total, parte conocida o valor inicial") var first: String
    @Parameter(title: "Porcentaje, parte del total o valor final") var second: String
    @Parameter(title: "Nuevo porcentaje (solo equivalencia)") var third: String?

    static var parameterSummary: some ParameterSummary {
        Switch(\.$mode) {
            Case(ShortcutMode.percentOf) {
                Summary("\(\.$mode) · El \(\.$second)% de \(\.$first)")
            }
            Case(ShortcutMode.total) {
                Summary("\(\.$mode) · Si el \(\.$second)% equivale a \(\.$first), calcular el total")
            }
            Case(ShortcutMode.ratio) {
                Summary("\(\.$mode) · ¿Qué porcentaje representa \(\.$second) de \(\.$first)?")
            }
            Case(ShortcutMode.equivalence) {
                Summary("\(\.$mode) · Si el \(\.$second)% equivale a \(\.$first), calcular el \(\.$third)%")
            }
            Case(ShortcutMode.discount) {
                Summary("\(\.$mode) · Descontar a \(\.$first) un \(\.$second)%")
            }
            Case(ShortcutMode.increase) {
                Summary("\(\.$mode) · Aumentar \(\.$first) un \(\.$second)%")
            }
            DefaultCase {
                Summary("\(\.$mode) · De \(\.$first) a \(\.$second)")
            }
        }
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let preferences = UserDefaults.standard
        let style = NumberStyle(rawValue: preferences.string(forKey: "numberStyle") ?? "") ?? .chilean
        let places = min(max(preferences.object(forKey: "decimalPlaces") as? Int ?? 2, 0), 12)
        let grouped = preferences.object(forKey: "usesGrouping") as? Bool ?? true
        let response = try ShortcutCalculator.calculate(mode: mode, first: first, second: second, third: third,
                                                        style: style, decimals: places, grouped: grouped)
        // Only the local engine and preferences are used. No history writes or network.
        return .result(value: response.primary, dialog: "\(response.dialog)")
    }
}

struct PorcentajesShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CalculatePercentageIntent(),
            phrases: [
                "Calcular porcentajes con \(.applicationName)",
                "Calcula un porcentaje en \(.applicationName)"
            ],
            shortTitle: "Calcular porcentajes",
            systemImageName: "percent"
        )
    }
}
