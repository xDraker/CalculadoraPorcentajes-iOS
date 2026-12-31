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
    @State private var pendingQuickConfirmation: QuickListConfirmation?

    private struct QuickListConfirmation {
        let text: String
        let style: NumberStyle
        let savedData: Data
        let ambiguities: [QuickPercentageAmbiguity]
    }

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
                            pendingQuickConfirmation = nil
                        }
                    Text("Ej.: 5; 12\(numberStyle.decimalSeparator)5; 19; 90")
                        .font(.caption).foregroundStyle(.primary)
                    Button(savedQuick ? "Guardado" : "Guardar lista") { saveQuick() }
                        .disabled(quickText == savedList || pendingQuickConfirmation != nil)
                        .accessibilityIdentifier("saveQuickPercentageList")
                    if let quickError {
                        Label(quickError, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .accessibilityIdentifier("quickPercentageError")
                    }
                    if let pending = pendingQuickConfirmation {
                        quickConfirmationSection(pending)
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
                    pendingQuickConfirmation = nil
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

    private func quickConfirmationSection(_ pending: QuickListConfirmation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Revisa los separadores")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text("Estos números admiten dos interpretaciones. Ambas se muestran con los separadores del formato activo (\(pending.style == .chilean ? "Chileno" : "Internacional")).")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(pending.ambiguities, id: \.position) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text("Valor \(item.position): \(item.input)").fontWeight(.semibold)
                    Text("Formato activo: \(item.activeValue)")
                    Text("Otro formato: \(item.alternateValue)")
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            Button {
                guard pending.text == quickText, pending.style == numberStyle, pending.savedData == quickData else {
                    pendingQuickConfirmation = nil
                    quickError = "La lista o el formato cambió. Revisa los valores y vuelve a guardar."
                    UIAccessibility.post(notification: .announcement, argument: quickError)
                    return
                }
                saveQuick(acceptAmbiguous: true)
            } label: {
                Text("Guardar según el formato activo")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("confirmQuickPercentageList")
            Button {
                pendingQuickConfirmation = nil
            } label: {
                Text("Seguir editando")
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("cancelQuickPercentageConfirmation")
        }
        .accessibilityIdentifier("quickPercentageConfirmation")
    }

    private func saveQuick(acceptAmbiguous: Bool = false) {
        do {
            let values = try QuickPercentagesPolicy.parse(quickText, style: numberStyle,
                knownValues: QuickPercentagesPolicy.decode(quickData),
                acceptAmbiguousUsingActiveFormat: acceptAmbiguous)
            quickData = QuickPercentagesPolicy.encode(values)
            // Canonicalize only after saving. Deduplicated values and spacing
            // should not leave a phantom unsaved draft.
            quickText = QuickPercentagesPolicy.text(values, style: numberStyle)
            quickError = nil
            pendingQuickConfirmation = nil
            savedQuick = true
        } catch QuickPercentagesIssue.confirmationRequired(let ambiguities) {
            quickError = nil
            pendingQuickConfirmation = .init(text: quickText, style: numberStyle, savedData: quickData, ambiguities: ambiguities)
            UIAccessibility.post(notification: .announcement, argument: "Confirma los valores con separadores ambiguos antes de guardar.")
        } catch {
            pendingQuickConfirmation = nil
            quickError = error.localizedDescription
            UIAccessibility.post(notification: .announcement, argument: error.localizedDescription)
        }
    }

    private func reloadQuick() {
        quickText = savedList
        quickError = nil
        pendingQuickConfirmation = nil
        savedQuick = false
    }
}
