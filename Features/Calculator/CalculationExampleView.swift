import SwiftUI

/// Always visible below the calculator; no separate screen is required.
struct CalculationExampleView: View {
    let model: CalculatorViewModel
    let onUse: () -> Void

    private var example: CalculationExample { .forMode(model.mode) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ejemplo de cálculo")
                .font(.headline)
                .accessibilityIdentifier("exampleHeading")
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
                Text(example.numericOperation(style: model.numberStyle, grouped: model.usesGrouping)
                     + " = " + model.format(result.value, unit: result.unit))
                    .font(.subheadline.monospacedDigit())
                    .accessibilityIdentifier("exampleOperation")
                Text("Resultado").font(.subheadline.weight(.semibold))
                Text(model.format(result.value, unit: result.unit))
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
        .foregroundStyle(.primary)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}
