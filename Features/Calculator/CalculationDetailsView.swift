import SwiftUI

struct CalculationDetailsView: View {
    let model: CalculatorViewModel
    let copy: (String) -> Void

    var body: some View {
        if let result = model.result {
            let representation = model.representation
            let rounded = model.isRounded
            if result.isApproximate || rounded || !result.details.isEmpty || representation != nil {
                VStack(alignment: .leading, spacing: 10) {
                    if !result.details.isEmpty || result.isApproximate || rounded {
                        Text("Detalles del cálculo")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    if result.isApproximate {
                        Text("El cálculo es aproximado.")
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                    if rounded, let full = model.fullResultText {
                        Text("Resultado redondeado. Copiar usa el valor mostrado.")
                            .font(.subheadline)
                        Text(full)
                            .font(.body.monospacedDigit())
                            .textSelection(.enabled)
                        Button("Copiar con más decimales") { copy(full) }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("copyFullResult")
                    }
                    ForEach(Array(result.details.enumerated()), id: \.offset) { index, detail in
                        let value = model.format(detail.value, unit: detail.unit)
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(detail.label).foregroundStyle(.primary)
                                Spacer(minLength: 8)
                                Text(value)
                                    .monospacedDigit().fontWeight(.semibold)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(detail.label).foregroundStyle(.primary)
                                Text(value)
                                    .monospacedDigit().fontWeight(.semibold)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(detail.label)
                        .accessibilityValue(value)
                        .accessibilityIdentifier("detail-value-\(index)")
                    }
                    if let representation {
                        if !result.details.isEmpty || result.isApproximate || rounded { Divider() }
                        PercentageRepresentationView(representation: representation, model: model,
                                                     identifier: "liveRepresentation")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }
}
