import SwiftUI

struct PercentageRepresentationView: View {
    let representation: PercentageRepresentation
    let model: CalculatorViewModel
    let identifier: String

    private var amount: String { model.format(representation.amount, unit: .quantity) }
    private var reference: String { model.format(representation.reference, unit: .quantity) }
    private var maximum: String { model.format(representation.maximum, unit: .quantity) }
    private var ratio: String { model.format(representation.percentOfReference, unit: .percent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Representación")
                .font(.subheadline.weight(.semibold))
            LabeledContent(representation.referenceLabel) {
                Text(reference).fontWeight(.semibold).foregroundStyle(.primary)
            }
            LabeledContent(representation.amountLabel) {
                Text(amount).fontWeight(.semibold).foregroundStyle(.primary)
            }
            Text(ratio + " de la referencia")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.primary)
            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(uiColor: .systemGray4))
                    if representation.amount > 0 {
                        Capsule().fill(Color(uiColor: .systemBlue))
                            .frame(width: width * CGFloat(min(max(representation.fillFraction, 0), 1)))
                    }
                    if representation.amount > representation.reference {
                        Rectangle().fill(Color.primary)
                            .frame(width: 2, height: 25)
                            .offset(x: max(0, min(width - 2, width * CGFloat(representation.referenceFraction) - 1)))
                    }
                }
                .frame(height: 18)
            }
            .frame(height: 25)
            HStack {
                Text("0")
                Spacer(minLength: 8)
                Text(maximum).multilineTextAlignment(.trailing)
            }
            .font(.caption.monospacedDigit())
            if representation.amount > representation.reference {
                Text("La marca indica la cantidad de referencia.")
                    .font(.caption)
            }
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Representación")
        .accessibilityValue("\(representation.referenceLabel): \(reference). \(representation.amountLabel): \(amount). \(ratio) de la referencia.")
        .accessibilityIdentifier(identifier)
    }
}
