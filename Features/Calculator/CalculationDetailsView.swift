import SwiftUI

/// Las cantidades largas conservan su tamaño de texto: si no caben junto a la
/// etiqueta, la fila pasa a dos líneas sin reducir la fuente.
struct CalculationValueRow: View {
    let label: String
    let value: String
    var spokenValue: String? = nil
    let identifier: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(label).fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 8)
                        valueText.fixedSize(horizontal: true, vertical: false)
                    }
                    stacked
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel(label)
        .accessibilityValue(spokenValue ?? value)
        .accessibilityIdentifier(identifier)
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
            valueText
        }
    }

    private var valueText: some View {
        Text(value)
            .monospacedDigit()
            .fontWeight(.semibold)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct CalculationDetailsView: View {
    let model: CalculatorViewModel
    let copy: (String) -> Void

    var body: some View {
        if let result = model.result {
            let representation = model.representation
            let rounded = model.isRounded
            let note = model.snapshot?.interpretationNote
            let showsDetails = !result.details.isEmpty || result.isApproximate || rounded || note != nil
            if showsDetails || representation != nil {
                VStack(alignment: .leading, spacing: 12) {
                    if showsDetails {
                        Text("Detalles del cálculo")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                    }
                    if result.isApproximate {
                        Text("El cálculo es aproximado.")
                            .font(.subheadline)
                    }
                    if rounded, let full = model.fullResultText {
                        Text("Resultado redondeado. Copiar usa el valor mostrado.")
                            .font(.subheadline)
                        Text(full)
                            .font(.body.monospacedDigit())
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel("Valor calculado: " + full)
                        Button {
                            copy(full)
                        } label: {
                            Text("Copiar con más decimales")
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("copyFullResult")
                    }
                    ForEach(Array(result.details.enumerated()), id: \.offset) { index, detail in
                        let value = PresentedCalculationValue(detail.value, unit: detail.unit,
                            style: model.numberStyle, decimals: model.decimalPlaces, grouped: model.usesGrouping)
                        CalculationValueRow(label: detail.label, value: value.visible,
                                            spokenValue: value.spoken, identifier: "detail-value-\(index)")
                    }
                    if let note {
                        Text(note)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("calculationInterpretation")
                    }
                    if let representation {
                        if showsDetails { Divider() }
                        PercentageRepresentationView(representation: representation, model: model,
                                                     identifier: "liveRepresentation")
                    }
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }
}
