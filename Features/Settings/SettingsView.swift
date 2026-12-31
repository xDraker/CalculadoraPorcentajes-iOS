import SwiftUI
import UIKit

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
    @State private var confirmsReset = false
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
                    .accessibilityIdentifier("numberStylePicker")
                    Stepper("Máximo de decimales: \(decimals)", value: $decimals, in: 0...12)
                    Toggle("Separadores de miles", isOn: $grouping)
                    Text(DecimalDisplay.string(Decimal(123456789) / 100000, style: numberStyle, decimals: decimals, grouped: grouping))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("numberFormatPreview")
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
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("quickPercentageInput")
                        .onChange(of: quickText) { _, _ in
                            if quickText != savedList { savedQuick = false }
                            quickError = nil
                        }
                    Text("Ej.: 5; 12\(numberStyle.decimalSeparator)5; 19; 90")
                        .font(.caption).foregroundStyle(.primary)
                    Button(savedQuick ? "Guardado" : "Guardar lista", action: saveQuick)
                        .disabled(quickText == savedList)
                        .accessibilityIdentifier("saveQuickPercentageList")
                    if let quickError {
                        Label(quickError, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .accessibilityIdentifier("quickPercentageError")
                    }
                    if quickText != savedList {
                        Button("Descartar cambios") { reloadQuick() }
                            .accessibilityIdentifier("discardQuickPercentageDraft")
                    }
                    Button("Restablecer porcentajes") { confirmsReset = true }
                        .confirmationDialog("¿Restablecer la lista?", isPresented: $confirmsReset, titleVisibility: .visible) {
                            Button("Restablecer", role: .destructive) {
                                quickData = QuickPercentagesPolicy.encode(QuickPercentagesPolicy.defaults)
                                reloadQuick()
                            }
                            Button("Cancelar", role: .cancel) {}
                        } message: {
                            Text("Se sustituirá la lista guardada y se descartarán los cambios pendientes.")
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
                    Text("La app calcula sin conexión. El historial se guarda en el dispositivo; iOS gestiona sus copias de seguridad. La copia usa el portapapeles local y puede utilizarse en otras apps del dispositivo. GitHub se abre solo al tocar su enlace.")
                        .font(.caption).foregroundStyle(.primary)
                }
            }
            .navigationTitle("Ajustes")
            .onChange(of: numberStyle, initial: true) { _, style in
                if let draftStyle, draftStyle != style {
                    let oldSavedList = QuickPercentagesPolicy.text(QuickPercentagesPolicy.decode(quickData), style: draftStyle)
                    if quickText == oldSavedList {
                        reloadQuick()
                    } else {
                        quickText = QuickPercentagesPolicy.reformatDraft(quickText, from: draftStyle, to: style)
                    }
                } else if draftStyle == nil {
                    reloadQuick()
                }
                draftStyle = style
            }
        }
    }

    private func saveQuick() {
        do {
            let values = try QuickPercentagesPolicy.parse(quickText, style: numberStyle)
            quickData = QuickPercentagesPolicy.encode(values)
            // Canonicalize only after saving. Deduplicated values and spacing
            // should not leave a phantom unsaved draft.
            quickText = QuickPercentagesPolicy.text(values, style: numberStyle)
            quickError = nil
            savedQuick = true
        } catch {
            quickError = error.localizedDescription
            UIAccessibility.post(notification: .announcement, argument: error.localizedDescription)
        }
    }

    private func reloadQuick() {
        quickText = savedList
        quickError = nil
        savedQuick = false
    }
}
