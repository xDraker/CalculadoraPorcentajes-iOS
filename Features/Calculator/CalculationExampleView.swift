import SwiftUI

/// Optional example below the actions, collapsed until requested.
struct CalculationExampleView: View {
    let model: CalculatorViewModel
    let onUse: () -> Void
    @State private var isExpanded = false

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
            .accessibilityValue(isExpanded ? "Desplegado" : "Contraído")
            .accessibilityHint(isExpanded ? "Oculta el ejemplo" : "Muestra el ejemplo")
            .accessibilityIdentifier("exampleHeading")
            if isExpanded {
                Divider()
                Text(example.displayInstruction(style: model.numberStyle, grouped: model.usesGrouping))
                    .font(.subheadline)
                ForEach(example.mode.presentationFieldIndices, id: \.self) { index in
                    LabeledContent(example.mode.presentationFieldLabel(at: index)) {
                        Text(example.displayInput(at: index, style: model.numberStyle, grouped: model.usesGrouping))
                            .fontWeight(.semibold).foregroundStyle(.primary)
                    }
                    .font(.subheadline)
                }
                Divider()
                Text("Operación").font(.subheadline.weight(.semibold))
                Text(example.formula)
                    .font(.subheadline)
                    .accessibilityIdentifier("exampleFormula")
                if let result = example.result {
                    let displayed = model.format(result.value, unit: result.unit)
                    let rounded = displayed != DecimalDisplay.full(result.value, unit: result.unit,
                        style: model.numberStyle, grouped: model.usesGrouping)
                    Text(example.numericOperation(style: model.numberStyle, grouped: model.usesGrouping)
                         + (rounded || result.isApproximate ? " ≈ " : " = ") + displayed)
                        .font(.subheadline.monospacedDigit())
                        .accessibilityIdentifier("exampleOperation")
                    Text("Resultado").font(.subheadline.weight(.semibold))
                    Text(displayed)
                        .font(.title.bold().monospacedDigit())
                        .accessibilityIdentifier("exampleResult")
                    ForEach(Array(result.details.enumerated()), id: \.offset) { _, detail in
                        LabeledContent(detail.label) {
                            Text(model.format(detail.value, unit: detail.unit))
                                .fontWeight(.semibold).foregroundStyle(.primary)
                        }
                        .font(.subheadline)
                    }
                    if let representation = PercentageRepresentation.make(mode: example.mode, inputs: example.inputs, result: result) {
                        Divider()
                        PercentageRepresentationView(representation: representation, model: model, identifier: "exampleRepresentation")
                    }
                }
                Button(model.hasInput ? "Reemplazar con estos valores" : "Usar estos valores", action: onUse)
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("loadExample")
                Text("No guarda el ejemplo en el historial.")
                    .font(.caption)
            }
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 18)
        .padding(.vertical, isExpanded ? 18 : 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}
