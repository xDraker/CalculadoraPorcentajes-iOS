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
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var availableWidth: CGFloat = 0
    @State private var copied = false
    @State private var saved = false
    @ScaledMetric(relativeTo: .title3) private var percentWidth: CGFloat = 70
    @ScaledMetric(relativeTo: .title3) private var quantityWidth: CGFloat = 108
    @ScaledMetric(relativeTo: .title3) private var digitColumn: CGFloat = 24
    @ScaledMetric(relativeTo: .title3) private var inputHeight: CGFloat = 44
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    let wide = availableWidth >= 900 && !typeSize.isAccessibilitySize
                    let layout = wide
                        ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
                        : AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                    layout {
                        VStack(alignment: .leading, spacing: 14) {
                            modeSelector.id("calculatorTop")
                            inputFields
                            quickPercentages
                        }
                        .frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 14) {
                            CalculationDetailsView(model: model, copy: copy)
                            if onRecord != nil { saveButton }
                            actions
                            if model.canUndoClear {
                                Button("Deshacer limpieza") { model.undoClear() }
                                    .frame(minHeight: 44)
                            }
                            CalculationExampleView(model: model) {
                                focusedIndex = nil
                                copied = false
                                saved = false
                                model.loadExample()
                                proxy.scrollTo("calculatorTop", anchor: .top)
                                haptic()
                            }
                            .id(model.mode)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: wide ? 1120 : 600)
                    .padding(18)
                    .padding(.bottom, 20)
                    .frame(maxWidth: .infinity)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { availableWidth = $0 }
                .onChange(of: focusedIndex) { _, index in
                    if let index {
                        proxy.scrollTo(index, anchor: .center)
                    } else {
                        let message = model.hasPendingConfirmation ? "Confirma los números antes de calcular."
                            : model.errorMessage ?? model.resultText.map({ "Resultado: " + $0 })
                        if let message { UIAccessibility.post(notification: .announcement, argument: message) }
                    }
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
                .toolbarBackground(Color(uiColor: .systemGroupedBackground), for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Button("±") {
                            if let index = focusedIndex { saved = false; copied = false; model.toggleSign(at: index) }
                        }
                        .accessibilityLabel("Cambiar signo")
                        Button(String(model.numberStyle.decimalSeparator)) {
                            if let index = focusedIndex {
                                let separator = String(model.numberStyle.decimalSeparator)
                                if !UIApplication.shared.sendAction(#selector(UITextField.insertPercentageSeparator(_:)),
                                                                   to: nil, from: separator, for: nil) {
                                    model.insertDecimal(at: index)
                                }
                            }
                        }
                        .accessibilityLabel("Separador decimal")
                        Spacer()
                        fieldNavigation(-1, "Anterior", "chevron.up")
                        fieldNavigation(1, "Siguiente", "chevron.down")
                        Button("Listo") { focusedIndex = nil }
                            .accessibilityIdentifier("closeKeyboard")
                    }
                }
            }
        }
        .tint(AppPalette.accent)
        .onChange(of: model.resultText) { _, _ in copied = false }
        .onChange(of: model.inputs) { _, _ in copied = false; saved = false }
    }

    private func fieldNavigation(_ offset: Int, _ label: String, _ icon: String) -> some View {
        let target = model.adjacentField(focusedIndex, offset: offset)
        return Button { focusedIndex = target } label: { Image(systemName: icon) }
            .accessibilityLabel(label)
            .disabled(target == nil)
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
        VStack(alignment: .leading, spacing: 12) {
            Text(model.mode.calculationDescription)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("calculationDescription")

            Text("Formato de entrada: " + model.numberStyle.title)
                .font(.body.weight(.medium))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("inputNumberStyle")

            ForEach(Array(model.mode.sentenceLines.enumerated()), id: \.offset) { _, row in
                SentenceFlow(spacing: 6) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, token in
                        sentenceToken(token)
                    }
                }
            }
            ForEach(model.mode.presentationFieldIndices, id: \.self) { index in
                if let reading = model.alternative(at: index) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.mode.presentationFieldLabel(at: index))
                            .font(.subheadline.weight(.semibold))
                        Text(reading.current == nil
                             ? "El número usa otro formato. ¿Quieres convertirlo?"
                             : "El número admite dos interpretaciones. Elige el valor correcto.")
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        if let current = reading.current {
                            Button("Usar " + current) {
                                resolveInput(at: index, useOther: false)
                            }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("confirmCurrentInput\(index)")
                        }
                        Button("Usar " + reading.other) {
                            resolveInput(at: index, useOther: true)
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("confirmAlternativeInput\(index)")
                    }
                    .accessibilityElement(children: .contain)
                }
            }
            if let message = model.errorMessage {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("calculationError")
            } else if model.hasPendingConfirmation {
                Text("Confirma los números para continuar.")
                    .font(.subheadline)
                    .accessibilityIdentifier("pendingInputConfirmation")
            } else if model.result == nil {
                Text("Completa los campos")
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("resultPlaceholder")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func resolveInput(at index: Int, useOther: Bool) {
        model.resolveInput(at: index, useOther: useOther)
        copied = false
        saved = false
        focusedIndex = nil
    }

    @ViewBuilder
    private func sentenceToken(_ token: CalculationSentenceToken) -> some View {
        switch token {
        case .text(let fragment):
            Text(fragment)
                .accessibilityHidden(true)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        case .input(let index):
            sentenceInput(index)
        case .result:
            inlineResult
        }
    }

    private func sentenceInput(_ index: Int) -> some View {
        let isPercentage = model.mode.percentageFieldIndices.contains(index)
        // Keep short entries compact; widen populated fields and grow with
        // Dynamic Type. SentenceFlow wraps the same native TextField to the
        // next line rather than cropping it. Longer values remain editable
        // through the field's native horizontal scrolling.
        let baseWidth = isPercentage ? percentWidth : quantityWidth
        let visibleDigits = CGFloat(min(model.input(at: index).count, 12))
        let width = max(baseWidth, visibleDigits * digitColumn + 24)
        return TextField("0", text: Binding(
            get: { model.input(at: index) },
            set: { copied = false; saved = false; model.updateInput($0, at: index) }
        ))
        .font(.title3.monospacedDigit().weight(.semibold))
        .multilineTextAlignment(.center)
        .keyboardType(.decimalPad)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .focused($focusedIndex, equals: index)
        .onSubmit { focusedIndex = model.adjacentField(index, offset: 1) }
        .submitLabel(model.adjacentField(index, offset: 1) == nil ? .done : .next)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(minWidth: 44, idealWidth: width, maxWidth: width)
        .frame(minHeight: max(44, inputHeight))
        .background(Color(uiColor: .tertiarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(AppPalette.accent.opacity(focusedIndex == index ? 1 : 0.4),
                              lineWidth: focusedIndex == index ? 2 : 1)
                .allowsHitTesting(false)
        }
        .accessibilityLabel(model.mode.presentationFieldLabel(at: index))
        .accessibilityIdentifier("input\(index)")
        .id(index)
    }

    private var inlineResult: some View {
        let text = model.resultText
        return Text(text ?? "—")
            .font(.title2.monospacedDigit().bold())
            .foregroundStyle(AppPalette.accent)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minWidth: 64, minHeight: 44)
            .background(AppPalette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .textSelection(.enabled)
            .accessibilityIdentifier(text == nil ? "inlineResultPlaceholder" : "resultPrimary")
            .accessibilityLabel(text.map { value in
                "Resultado: " + value + (model.result?.unit == .percent ? "" : model.result?.visualPercentage.map {
                    ". Proporción: " + model.format($0, unit: .percent)
                } ?? "")
            } ?? "Resultado pendiente")
            .accessibilityHint(model.snapshot?.summary(style: model.numberStyle, grouped: model.usesGrouping) ?? "")
    }

    @ViewBuilder private var quickPercentages: some View {
        if let index = focusedIndex.flatMap({ model.mode.percentageFieldIndices.contains($0) ? $0 : nil })
            ?? model.mode.percentageFieldIndices.last {
            VStack(alignment: .leading, spacing: 8) {
                Text(model.mode == .equivalence ? "Aplicar a " + model.mode.fieldLabels[index].lowercased() : "Porcentajes rápidos")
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

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { copyButton; clearButton }
            VStack(spacing: 10) { copyButton; clearButton }
        }
    }

    // Preserve native Liquid Glass in the system tab/navigation bars. The
    // action buttons use solid, predictable contrast in every appearance.
    private func copy(_ value: String) {
        guard model.snapshot != nil, !model.hasPendingConfirmation else { return }
        LocalClipboard.copy(value)
        if let onRecord { saved = onRecord() }
        copied = true
        focusedIndex = nil
        if model.hapticsEnabled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }

    private var copyButton: some View {
        Button {
            if let value = model.resultText { copy(value) }
        } label: {
            Label(copied ? "Copiado" : "Copiar", systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(AppPalette.copyBackground, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(model.result == nil)
        .accessibilityHint(onRecord == nil ? "" : "También guarda el cálculo en el historial")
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
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!model.hasInput)
        .accessibilityIdentifier("clearCalculation")
    }

    private var saveButton: some View {
        Button {
            guard model.snapshot != nil, !model.hasPendingConfirmation else { return }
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

// Send the accessory action through the responder chain so insertion respects
// the selection on iOS 17 as well as newer systems.
extension UITextField {
    @objc fileprivate func insertPercentageSeparator(_ separator: NSString) {
        guard let selection = selectedTextRange,
              let left = textRange(from: beginningOfDocument, to: selection.start),
              let right = textRange(from: selection.end, to: endOfDocument) else { return }
        let before = self.text(in: left) ?? ""
        let after = self.text(in: right) ?? ""
        guard !(before + after).contains(separator as String) else { return }
        let prefix = ["", "-", "−", "+"].contains(before) ? "0" : ""
        insertText(prefix + (separator as String))
    }
}
