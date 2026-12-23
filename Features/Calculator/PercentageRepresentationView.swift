import SwiftUI

struct PercentageRepresentationView: View {
    let representation: PercentageRepresentation
    let model: CalculatorViewModel
    let identifier: String

    @ScaledMetric(relativeTo: .headline) private var valueHeight: CGFloat = 28
    @ScaledMetric(relativeTo: .headline) private var arrowHeight: CGFloat = 18
    @ScaledMetric(relativeTo: .headline) private var barHeight: CGFloat = 30
    @ScaledMetric(relativeTo: .caption) private var characterWidth: CGFloat = 9

    private var amount: String { model.format(representation.amount, unit: .quantity) }
    private var reference: String { model.format(representation.reference, unit: .quantity) }
    private var maximum: String { model.format(representation.maximum, unit: .quantity) }
    private var ratio: String { model.format(representation.percentOfReference, unit: .percent) }
    private let fill = Color(red: 0, green: 0.26, blue: 0.60)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Representación")
                .font(.subheadline.weight(.semibold))
            // A labeled arrow points at the quantity on the same scale as the
            // colored bar. The percent is shown within that part when it fits.
            GeometryReader { geometry in
                let width = geometry.size.width
                let layout = PercentageRulerLayout(width: Double(width),
                    markerFraction: representation.fillFraction,
                    referenceFraction: representation.referenceFraction)
                let inset = CGFloat(layout.inset)
                let plotWidth = CGFloat(layout.plotWidth)
                let markerX = CGFloat(layout.markerX)
                let fillWidth = CGFloat(layout.fillWidth)
                let labelWidth = min(width, max(50, CGFloat(amount.count) * characterWidth + 18))
                let ratioWidth = CGFloat(ratio.count) * characterWidth + 20
                let barY = valueHeight + arrowHeight + barHeight / 2
                let fitsInside = fillWidth >= ratioWidth
                ZStack(alignment: .topLeading) {
                    Text(amount)
                        .font(.headline.monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .frame(width: labelWidth, height: valueHeight)
                        .position(x: CGFloat(layout.labelCenter(labelWidth: Double(labelWidth))), y: valueHeight / 2)
                    Image(systemName: "arrow.down")
                        .font(.system(size: max(12, arrowHeight - 2), weight: .semibold))
                        .frame(width: 20, height: arrowHeight)
                        .position(x: markerX, y: valueHeight + arrowHeight / 2)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6).fill(Color(uiColor: .systemGray4))
                        if fillWidth > 0 {
                            Rectangle().fill(fill).frame(width: fillWidth)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .frame(width: plotWidth, height: barHeight)
                    .position(x: inset + plotWidth / 2, y: barY)
                    // Mark the 100% reference on extended scales.
                    if representation.amount > representation.reference {
                        Rectangle().fill(Color.primary)
                            .frame(width: 2, height: barHeight + 6)
                            .position(x: CGFloat(layout.referenceX), y: barY)
                    }
                    if fitsInside {
                        Text(ratio)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(width: max(0, fillWidth - 8), height: barHeight)
                            .position(x: inset + fillWidth / 2, y: barY)
                    }
                    // A narrow colored segment cannot hold readable text.
                    // Put the percent beside it on the unfilled portion.
                    if !fitsInside {
                        let remainingWidth = max(0, plotWidth - fillWidth)
                        let hasRoom = remainingWidth >= ratioWidth
                        Text(ratio)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.primary)
                            .lineLimit(1).minimumScaleFactor(0.45)
                            .frame(width: hasRoom ? max(0, remainingWidth - 8) : max(0, plotWidth - 16), height: barHeight)
                            .background {
                                if !hasRoom {
                                    Color(uiColor: .systemBackground)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                            .position(x: hasRoom ? inset + fillWidth + remainingWidth / 2 : width / 2, y: barY)
                    }
                }
            }
            .frame(height: valueHeight + arrowHeight + barHeight)
            HStack(alignment: .top) {
                Text("0")
                Spacer(minLength: 8)
                Text(maximum).multilineTextAlignment(.trailing)
            }
            .font(.caption.monospacedDigit())
            .padding(.horizontal, 12)
            if representation.amount > representation.reference {
                Text("Marca del 100%: \(reference)")
                    .font(.caption)
            }
            Text(representation.amountLabel + " · " + representation.referenceLabel)
                .font(.caption)
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Representación")
        .accessibilityValue("\(representation.referenceLabel): \(reference). \(representation.amountLabel): \(amount). \(ratio) de la referencia.")
        .accessibilityIdentifier(identifier)
    }
}
