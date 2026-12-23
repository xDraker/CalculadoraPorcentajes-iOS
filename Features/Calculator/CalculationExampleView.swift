import SwiftUI

struct CalculationExampleView: View {
    @Environment(\.dismiss) private var dismiss
    let model: CalculatorViewModel
    let onUse: () -> Void

    private var example: CalculationExample { .forMode(model.mode) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(model.mode.title)
                        .font(.title2.bold())
                    Text(example.displayInstruction(style: model.numberStyle, grouped: model.usesGrouping))
                        .font(.body)
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(example.mode.fieldLabels.enumerated()), id: \.offset) { index, label in
                            LabeledContent(label, value: example.displayInput(at: index, style: model.numberStyle, grouped: model.usesGrouping))
                                .font(.body)
                        }
                        Divider()
                        Text("Operación").font(.subheadline.weight(.semibold))
                        Text(example.formula)
                            .font(.body)
                            .accessibilityIdentifier("exampleFormula")
                        if let result = example.result {
                            Text(example.numericOperation(style: model.numberStyle, grouped: model.usesGrouping)
                                 + " = " + model.format(result.value, unit: result.unit))
                                .font(.subheadline.monospacedDigit())
                                .accessibilityIdentifier("exampleOperation")
                            Text("Resultado").font(.subheadline.weight(.semibold))
                            Text(model.format(result.value, unit: result.unit))
                                .font(.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit())
                                .accessibilityIdentifier("exampleResult")
                            ForEach(Array(result.details.enumerated()), id: \.offset) { _, detail in
                                LabeledContent(detail.label, value: model.format(detail.value, unit: detail.unit))
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                    Button(model.hasInput ? "Reemplazar con ejemplo" : "Usar ejemplo", action: onUse)
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("loadExample")
                    Text("Solo se carga en la calculadora; no se guarda en el historial.")
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: 600)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Ejemplo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                        .accessibilityIdentifier("closeExample")
                }
            }
        }
        .tint(AppPalette.accent)
    }
}
