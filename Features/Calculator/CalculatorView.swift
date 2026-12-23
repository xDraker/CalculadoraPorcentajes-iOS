import SwiftUI
import UIKit

struct CalculatorRootView: View {
    @State private var model = CalculatorViewModel()

    var body: some View {
        CalculatorView(model: model)
    }
}

struct CalculatorView: View {
    @Bindable var model: CalculatorViewModel
    var onRecord: (() -> Bool)? = nil
    @FocusState private var focusedIndex: Int?
    @State private var copied = false
    @State private var saved = false
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        modeSelector.id("calculatorTop")
                        inputFields
                        quickPercentages
                        resultCard
                        if onRecord != nil { saveButton }
                        actions
                        CalculationExampleView(model: model) {
                            focusedIndex = nil
                            copied = false
                            saved = false
                            model.loadExample()
                            proxy.scrollTo("calculatorTop", anchor: .top)
                            haptic()
                        }
                    }
                    .frame(maxWidth: 600)
                    .padding(18)
                    .padding(.bottom, 20)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                // Keep scrolling text inside the viewport. Native tab and
                // navigation controls still use Liquid Glass on iOS 26.
                .calculatorScrollBoundary()
                .clipped()
                .padding(.vertical, 1)
                .safeAreaPadding(.bottom, 36)
                .accessibilityIdentifier("calculatorScroll")
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle("Porcentajes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Button("±") {
                            if let index = focusedIndex { saved = false; copied = false; model.toggleSign(at: index) }
                        }
                        .accessibilityLabel("Cambiar signo")
                        Button(String(model.numberStyle.decimalSeparator)) {
                            if let index = focusedIndex { saved = false; copied = false; model.insertDecimal(at: index) }
                        }
                        .accessibilityLabel("Separador decimal")
                        Spacer()
                        Button("Listo") { focusedIndex = nil }
                            .accessibilityIdentifier("closeKeyboard")
                    }
                }
            }
        }
        .tint(AppPalette.accent)
        .onChange(of: model.inputs) { _, _ in copied = false; saved = false }
    }

    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tipo de cálculo")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Menu {
                ForEach(CalculationMode.presentationOrder) { mode in
                    Button {
                        focusedIndex = nil
                        copied = false
                        saved = false
                        model.selectMode(mode)
                        haptic()
                    } label: {
                        if mode == model.mode { Label(mode.title, systemImage: "checkmark") }
                        else { Text(mode.title) }
                    }
                    .accessibilityIdentifier("mode-" + mode.rawValue)
                }
            } label: {
                HStack {
                    Text(model.mode.title).font(.headline)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                }
                .frame(minHeight: 48)
                .padding(.horizontal, 14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            }
            .accessibilityLabel("Tipo de cálculo")
            .accessibilityValue(model.mode.title)
            .accessibilityIdentifier("calculationMode")
        }
    }

    private var inputFields: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(model.mode.presentationFieldIndices, id: \.self) { index in
                let title = model.mode.presentationFieldLabel(at: index)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    TextField("0", text: Binding(
                        get: { model.input(at: index) },
                        set: { copied = false; saved = false; model.updateInput($0, at: index) }
                    ))
                    .font(.title2.monospacedDigit())
                    .keyboardType(.decimalPad)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedIndex, equals: index)
                    .padding(14)
                    .frame(minHeight: 52)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel(title)
                    .accessibilityIdentifier("input\(index)")
                }
            }
        }
    }

    @ViewBuilder private var quickPercentages: some View {
        if let index = focusedIndex.flatMap({ model.mode.percentageFieldIndices.contains($0) ? $0 : nil })
            ?? model.mode.percentageFieldIndices.last {
            VStack(alignment: .leading, spacing: 8) {
                Text(model.mode == .equivalence ? "Porcentajes rápidos · " + model.mode.fieldLabels[index] : "Porcentajes rápidos")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(model.quickPercentages, id: \.self) { percent in
                            Button {
                                model.useQuickPercentage(percent, focusedIndex: index)
                                copied = false
                                saved = false
                                haptic()
                            } label: {
                                Text(DecimalDisplay.result(percent, unit: .percent, style: model.numberStyle, decimals: 38))
                                    .font(.subheadline.weight(.medium))
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Resultado")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            if let result = model.result, let text = model.resultText {
                Text(text)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("resultPrimary")
                    .accessibilityLabel("Resultado: " + text + (result.visualPercentage.map {
                        ". Proporción: " + model.format($0, unit: .percent)
                    } ?? ""))
                if result.isApproximate {
                    Text("Resultado aproximado por precisión decimal")
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
                ForEach(Array(result.details.enumerated()), id: \.offset) { index, detail in
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(detail.label).foregroundStyle(.primary)
                            Spacer(minLength: 8)
                            Text(model.format(detail.value, unit: detail.unit))
                                .monospacedDigit().fontWeight(.semibold)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(detail.label).foregroundStyle(.primary)
                            Text(model.format(detail.value, unit: detail.unit))
                                .monospacedDigit().fontWeight(.semibold)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(detail.label)
                    .accessibilityValue(model.format(detail.value, unit: detail.unit))
                    .accessibilityIdentifier("detail-value-\(index)")
                }
                if let snapshot = model.snapshot,
                   let representation = PercentageRepresentation.make(mode: snapshot.mode, inputs: snapshot.inputs, result: result) {
                    Divider()
                    PercentageRepresentationView(representation: representation, model: model, identifier: "liveRepresentation")
                }
            } else if let message = model.errorMessage {
                Text(message).foregroundStyle(.primary)
                    .accessibilityIdentifier("calculationError")
            } else {
                Text("Completa los campos")
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("resultPlaceholder")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { copyButton; clearButton }
            VStack(spacing: 10) { copyButton; clearButton }
        }
    }

    // Preserve native Liquid Glass in the system tab/navigation bars. The
    // action buttons use solid, predictable contrast in every appearance.
    private var copyButton: some View {
        Button {
            guard let result = model.resultText else { return }
            LocalClipboard.copy(result)
            if let onRecord { saved = onRecord() }
            copied = true
            focusedIndex = nil
            if model.hapticsEnabled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        } label: {
            Label(copied ? "Copiado" : "Copiar", systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color(red: 0, green: 0.26, blue: 0.60), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(model.result == nil)
        .accessibilityIdentifier("copyResult")
    }

    private var clearButton: some View {
        Button {
            focusedIndex = nil
            copied = false
            saved = false
            model.clear()
            haptic()
        } label: {
            Label("Limpiar", systemImage: "xmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!model.hasInput)
        .accessibilityIdentifier("clearCalculation")
    }

    private var saveButton: some View {
        Button {
            if let onRecord, onRecord() {
                saved = true
                focusedIndex = nil
                haptic()
            }
        } label: {
            Label(saved ? "Guardado" : "Guardar", systemImage: saved ? "checkmark.circle" : "clock.badge.plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .disabled(model.result == nil)
        .accessibilityIdentifier("saveCalculation")
    }

    private func haptic() {
        if model.hapticsEnabled { UISelectionFeedbackGenerator().selectionChanged() }
    }
}

private extension View {
    @ViewBuilder
    func calculatorScrollBoundary() -> some View {
        if #available(iOS 26.0, *) {
            // Avoid an additional blur over the calculator content while
            // preserving the native glass controls outside its viewport.
            self.scrollEdgeEffectHidden(true, for: [.top, .bottom])
        } else {
            self
        }
    }
}
