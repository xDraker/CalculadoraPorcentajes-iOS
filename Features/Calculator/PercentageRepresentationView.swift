import SwiftUI

struct PercentageRepresentationView: View {
    let representation: PercentageRepresentation
    let model: CalculatorViewModel
    let identifier: String

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var arrowHeight: CGFloat = 18
    @ScaledMetric(relativeTo: .headline) private var barHeight: CGFloat = 30

    private var amount: String { model.format(representation.amount, unit: .quantity) }
    private var reference: String { model.format(representation.reference, unit: .quantity) }
    private var maximum: String { model.format(representation.maximum, unit: .quantity) }
    private var ratio: String { model.format(representation.percentOfReference, unit: .percent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Representación")
                .font(.subheadline.weight(.semibold))
            if typeSize.isAccessibilitySize {
                Text(representation.referenceLabel + ": " + reference)
                Text(representation.amountLabel + ": " + amount)
                Text(ratio + " de la referencia").bold()
                    .foregroundStyle(AppPalette.accent)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(amount).fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 12)
                        Text(ratio + " de la referencia")
                            .foregroundStyle(AppPalette.accent)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    VStack(alignment: .leading) {
                        Text(amount)
                        Text(ratio + " de la referencia")
                            .foregroundStyle(AppPalette.accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.headline.monospacedDigit())
                .fixedSize(horizontal: false, vertical: true)
                ruler
                HStack(alignment: .top) {
                    Text("0")
                    Spacer(minLength: 8)
                    Text(maximum).multilineTextAlignment(.trailing)
                }
                .font(.caption.monospacedDigit())
                .padding(.horizontal, 12)
                if representation.amount > representation.reference {
                    Text("Marca del 100%: \(reference)").font(.caption)
                }
                Text(representation.amountLabel + " · " + representation.referenceLabel)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Representación")
        .accessibilityValue("\(representation.referenceLabel): \(reference). \(representation.amountLabel): \(amount). \(ratio) de la referencia.")
        .accessibilityIdentifier(identifier)
    }

    // Keep text outside the plot so labels never obscure the reference tick.
    private var ruler: some View {
        GeometryReader { geometry in
            let layout = PercentageRulerLayout(width: Double(geometry.size.width),
                markerFraction: representation.fillFraction,
                referenceFraction: representation.referenceFraction)
            let barY = arrowHeight + barHeight / 2
            ZStack(alignment: .topLeading) {
                Image(systemName: "arrow.down")
                    .font(.subheadline.bold())
                    .position(x: CGFloat(layout.markerX), y: arrowHeight / 2)
                ZStack(alignment: .leading) {
                    Color(uiColor: .systemGray5)
                    AppPalette.accent.frame(width: CGFloat(layout.fillWidth))
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: CGFloat(layout.plotWidth), height: barHeight)
                .position(x: geometry.size.width / 2, y: barY)
                if representation.amount > representation.reference {
                    Rectangle().fill(Color(uiColor: .systemBackground))
                        .frame(width: 3, height: barHeight)
                        .position(x: CGFloat(layout.referenceX), y: barY)
                }
            }
        }
        .frame(height: arrowHeight + barHeight)
    }
}
