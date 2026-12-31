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

enum ShortcutInputFormat: String, AppEnum, CaseIterable {
    case automatic, chilean, international

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Formato de entrada" }
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [
            .automatic: "Automático (sin ambigüedad)",
            .chilean: "Chileno (1.234,56)",
            .international: "Internacional (1,234.56)"
        ]
    }

    var numberStyle: NumberStyle? {
        switch self {
        case .automatic: nil
        case .chilean: .chilean
        case .international: .international
        }
    }
}

struct AmbiguousShortcutInput: LocalizedError, Equatable, Sendable {
    let field: String
    let text: String
    let chilean: String
    let international: String

    var errorDescription: String? {
        "\(field): «\(text)» es ambiguo (formato chileno: \(chilean); internacional: \(international), valores mostrados en el formato de salida, sin separador de miles). Selecciona explícitamente el formato de entrada en Atajos o escribe el valor sin ambigüedad."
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
                          style: NumberStyle = .chilean, decimals: Int = 2, grouped: Bool = true,
                          inputStyle: NumberStyle? = nil) throws -> ShortcutResponse {
        var fields = [first, second]
        if mode == .equivalence {
            guard let third, !third.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw CalculationError.emptyField
            }
            fields.append(third)
        }
        let values = try fields.enumerated().map { index, text in
            if let inputStyle { return try DecimalInput.parse(text, style: inputStyle) }
            let chilean = try? DecimalInput.parse(text, style: .chilean)
            let international = try? DecimalInput.parse(text, style: .international)
            if let chilean, let international, chilean != international {
                throw AmbiguousShortcutInput(
                    field: mode.calculationMode.presentationFieldLabel(at: index),
                    text: text,
                    chilean: DecimalDisplay.full(chilean, unit: .quantity, style: style, grouped: false),
                    international: DecimalDisplay.full(international, unit: .quantity, style: style, grouped: false)
                )
            }
            if let value = chilean ?? international { return value }
            // Preserve the engine's precise validation error if neither format accepts the value.
            return try DecimalInput.parse(text, style: style)
        }
        let result = try PercentageCalculator.calculate(mode.calculationMode, inputs: values)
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
        IntentDescription("Calcula porcentajes sin abrir la aplicación. Detecta números ambiguos o permite elegir el formato de entrada. El tercer valor solo corresponde a equivalencias.")
    }
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Modalidad", default: .percentOf) var mode: ShortcutMode
    @Parameter(title: "Cantidad, total, parte conocida o valor inicial") var first: String
    @Parameter(title: "Porcentaje, parte del total o valor final") var second: String
    @Parameter(title: "Nuevo porcentaje (solo equivalencia)") var third: String?
    @Parameter(title: "Formato de entrada", default: .automatic) var inputFormat: ShortcutInputFormat

    static var parameterSummary: some ParameterSummary {
        Switch(\.$mode) {
            Case(ShortcutMode.percentOf) {
                Summary("\(\.$mode) · El \(\.$second)% de \(\.$first) · \(\.$inputFormat)")
            }
            Case(ShortcutMode.total) {
                Summary("\(\.$mode) · Si el \(\.$second)% equivale a \(\.$first), calcular el total · \(\.$inputFormat)")
            }
            Case(ShortcutMode.ratio) {
                Summary("\(\.$mode) · ¿Qué porcentaje representa \(\.$second) de \(\.$first)? · \(\.$inputFormat)")
            }
            Case(ShortcutMode.equivalence) {
                Summary("\(\.$mode) · Si el \(\.$second)% equivale a \(\.$first), calcular el \(\.$third)% · \(\.$inputFormat)")
            }
            Case(ShortcutMode.discount) {
                Summary("\(\.$mode) · Descontar a \(\.$first) un \(\.$second)% · \(\.$inputFormat)")
            }
            Case(ShortcutMode.increase) {
                Summary("\(\.$mode) · Aumentar \(\.$first) un \(\.$second)% · \(\.$inputFormat)")
            }
            DefaultCase {
                Summary("\(\.$mode) · De \(\.$first) a \(\.$second) · \(\.$inputFormat)")
            }
        }
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let preferences = UserDefaults.standard
        let style = NumberStyle(rawValue: preferences.string(forKey: "numberStyle") ?? "") ?? .chilean
        let places = min(max(preferences.object(forKey: "decimalPlaces") as? Int ?? 2, 0), 12)
        let grouped = preferences.object(forKey: "usesGrouping") as? Bool ?? true
        let response = try ShortcutCalculator.calculate(mode: mode, first: first, second: second, third: third,
                                                        style: style, decimals: places, grouped: grouped,
                                                        inputStyle: inputFormat.numberStyle)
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
