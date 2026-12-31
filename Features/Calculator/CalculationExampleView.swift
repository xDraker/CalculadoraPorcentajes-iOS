import SwiftUI

/// Optional example below the actions, collapsed until requested.
struct CalculationExampleView: View {
    let model: CalculatorViewModel
    let onUse: () -> Void
    @State private var isExpanded = false
    @State private var confirmsReplacement = false

    private var example: CalculationExample { .forMode(model.mode) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack {
                    Text("Ejemplo de cálculo")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 12)
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppPalette.accent)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ejemplo de cálculo")
            .accessibilityAddTraits(.isHeader)
            .accessibilityValue(isExpanded ? "Desplegado" : "Contraído")
            .accessibilityHint(isExpanded ? "Oculta el ejemplo" : "Muestra el ejemplo")
            .accessibilityIdentifier("exampleHeading")
            if isExpanded {
                Divider()
                Text(example.displayInstruction(style: model.numberStyle, grouped: model.usesGrouping))
                    .font(.subheadline)
                ForEach(example.mode.presentationFieldIndices, id: \.self) { index in
                    CalculationValueRow(label: example.mode.presentationFieldLabel(at: index),
                                        value: example.displayInput(at: index, style: model.numberStyle, grouped: model.usesGrouping),
                                        identifier: "example-input-\(index)")
                        .font(.subheadline)
                }
                Text("Operación")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(example.formula)
                    .font(.subheadline)
                    .accessibilityIdentifier("exampleFormula")
                if let result = example.result {
                    let presented = PresentedCalculationValue(result.value, unit: result.unit,
                        style: model.numberStyle, decimals: model.decimalPlaces, grouped: model.usesGrouping)
                    let approximate = presented.isRounded || result.isApproximate
                    Text(example.numericOperation(style: model.numberStyle, grouped: model.usesGrouping)
                         + (approximate ? " ≈ " : " = ") + presented.text)
                        .font(.subheadline.monospacedDigit())
                        .accessibilityIdentifier("exampleOperation")
                    Text("Resultado").font(.subheadline.weight(.semibold))
                    Text(approximate ? "≈ " + presented.text : presented.text)
                        .font(.title.bold().monospacedDigit())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(approximate ? "Aproximadamente " + presented.text : presented.text)
                        .accessibilityIdentifier("exampleResult")
                    ForEach(Array(result.details.enumerated()), id: \.offset) { index, detail in
                        let value = PresentedCalculationValue(detail.value, unit: detail.unit,
                            style: model.numberStyle, decimals: model.decimalPlaces, grouped: model.usesGrouping)
                        CalculationValueRow(label: detail.label, value: value.visible,
                                            spokenValue: value.spoken, identifier: "example-detail-\(index)")
                            .font(.subheadline)
                    }
                    if let representation = PercentageRepresentation.make(mode: example.mode, inputs: example.inputs, result: result) {
                        Divider()
                        PercentageRepresentationView(representation: representation, model: model, identifier: "exampleRepresentation")
                    }
                }
                Button {
                    if model.hasInput { confirmsReplacement = true }
                    else { onUse() }
                } label: {
                    Text(model.hasInput ? "Reemplazar con estos valores" : "Usar estos valores")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("loadExample")
                Text("No guarda el ejemplo en el historial.")
                    .font(.caption)
            }
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 16)
        .padding(.vertical, isExpanded ? 16 : 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .confirmationDialog("¿Reemplazar los valores de esta operación?", isPresented: $confirmsReplacement, titleVisibility: .visible) {
            Button("Reemplazar valores", role: .destructive, action: onUse)
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("El historial no se modificará.")
        }
    }
}
