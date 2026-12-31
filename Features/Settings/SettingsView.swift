import SwiftUI

struct SettingsView: View {
    @Binding var appearance: String
    @Binding var style: String
    @Binding var decimals: Int
    @Binding var grouping: Bool
    @Binding var haptics: Bool
    @Binding var historyEnabled: Bool
    @Binding var quickData: Data
    let storageAvailable: Bool

    @State private var quickText = ""
    @State private var quickError: String?
    @State private var savedQuick = false
    @State private var draftStyle: NumberStyle?
    private var savedList: String {
        QuickPercentagesPolicy.text(QuickPercentagesPolicy.decode(quickData), style: numberStyle)
    }

    private var numberStyle: NumberStyle { NumberStyle(rawValue: style) ?? .chilean }
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Apariencia") {
                    Picker("Tema", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .accessibilityIdentifier("appearancePicker")
                    Toggle("Respuesta háptica", isOn: $haptics)
                }
                Section("Formato numérico") {
                    Picker("Separadores", selection: $style) {
                        ForEach(NumberStyle.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    Stepper("Máximo de decimales: \(decimals)", value: $decimals, in: 0...12)
                    Toggle("Separadores de miles", isOn: $grouping)
                    Text(DecimalDisplay.string(Decimal(123456789) / 100000, style: numberStyle, decimals: decimals, grouped: grouping))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.primary)
                    Text("Copiar usa el valor mostrado. Si se redondea, puedes copiar más decimales. Los valores pequeños conservan cifras suficientes para distinguirlos de cero.")
                        .font(.caption)
                }
                Section("Historial") {
                    Toggle("Guardar historial", isOn: $historyEnabled)
                        .accessibilityIdentifier("historyEnabled")
                        .disabled(!storageAvailable)
                    Text("Se guarda al copiar o tocar Guardar. Escribir no guarda cálculos. Desactivar no borra los registros existentes.")
                        .font(.caption).foregroundStyle(.primary)
                }
                Section("Porcentajes rápidos") {
                    TextField("Separar con punto y coma", text: $quickText, axis: .vertical)
                        .accessibilityIdentifier("quickPercentageInput")
                        .onChange(of: quickText) { _, _ in savedQuick = false; quickError = nil }
                    Text("Ej.: 5; 10; 19; 90")
                        .font(.caption).foregroundStyle(.primary)
                    Button(savedQuick ? "Guardado" : "Guardar lista") {
                        do {
                            quickData = QuickPercentagesPolicy.encode(try QuickPercentagesPolicy.parse(quickText, style: numberStyle))
                            quickError = nil
                            savedQuick = true
                        } catch { quickError = "Ingresa de 1 a 24 números válidos, separados por punto y coma." }
                    }
                    if let quickError { Text(quickError).foregroundStyle(.red).font(.caption) }
                    if quickText != savedList {
                        Button("Descartar cambios") { reloadQuick() }
                    }
                    Button("Restablecer porcentajes") {
                        quickData = QuickPercentagesPolicy.encode(QuickPercentagesPolicy.defaults)
                        reloadQuick()
                    }
                }
                Section("Acerca de") {
                    LabeledContent("Versión", value: version)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Versión")
                        .accessibilityValue(version)
                        .accessibilityIdentifier("appVersion")
                    if let url = URL(string: "https://github.com/xDraker/CalculadoraPorcentajes-iOS") {
                        Link("Repositorio de GitHub", destination: url)
                    }
                    Text("La app calcula sin conexión y guarda el historial localmente. GitHub se abre solo al tocar el enlace.")
                        .font(.caption).foregroundStyle(.primary)
                }
            }
            .navigationTitle("Ajustes")
            .onChange(of: numberStyle, initial: true) { _, style in
                if let draftStyle, draftStyle != style {
                    quickText = String(quickText.map { $0 == "." ? "," : ($0 == "," ? "." : $0) })
                } else if draftStyle == nil {
                    reloadQuick()
                }
                draftStyle = style
            }
        }
    }

    private func reloadQuick() {
        quickText = savedList
        quickError = nil
        savedQuick = false
    }
}
