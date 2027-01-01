import SwiftUI

struct PercentageRepresentationView: View {
    let representation: PercentageRepresentation
    let model: CalculatorViewModel
    let identifier: String

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var arrowHeight: CGFloat = 18
    @ScaledMetric(relativeTo: .headline) private var barHeight: CGFloat = 30

    private func formatted(_ value: Decimal, unit: CalculationUnit = .quantity) -> PresentedCalculationValue {
        PresentedCalculationValue(value, unit: unit, style: model.numberStyle,
                                  decimals: model.decimalPlaces, grouped: model.usesGrouping)
    }

    var body: some View {
        let amount = formatted(representation.amount)
        let reference = formatted(representation.reference)
        let maximum = formatted(representation.maximum)
        let ratio = formatted(representation.percentOfReference, unit: .percent)
        VStack(alignment: .leading, spacing: 8) {
            Text("Representación")
                .font(.headline)
            CalculationValueRow(label: representation.amountLabel, value: amount.visible,
                                spokenValue: amount.spoken, identifier: identifier + "-amount")
            CalculationValueRow(label: representation.referenceLabel, value: reference.visible,
                                spokenValue: reference.spoken, identifier: identifier + "-reference")
            Text(ratio.visible + " de la referencia")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            if !typeSize.isAccessibilitySize {
                ruler
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("0").fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 8)
                        Text(maximum.visible).fixedSize(horizontal: true, vertical: false)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Inicio: 0")
                        Text("Fin: " + maximum.visible)
                    }
                }
                .font(.subheadline.monospacedDigit())
                .padding(.horizontal, 12)
                .fixedSize(horizontal: false, vertical: true)
                if representation.amount > representation.reference {
                    Text("La marca vertical indica el 100% de la referencia.")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel("Representación")
        .accessibilityValue("\(representation.referenceLabel): \(reference.spoken). \(representation.amountLabel): \(amount.spoken). \(ratio.spoken) de la referencia.")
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
                    AppPalette.plotTrack
                    AppPalette.plotFill.frame(width: CGFloat(layout.fillWidth))
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: CGFloat(layout.plotWidth), height: barHeight)
                .position(x: geometry.size.width / 2, y: barY)
                if representation.amount > representation.reference {
                    Rectangle().fill(AppPalette.plotReferenceMark)
                        .frame(width: 3, height: barHeight)
                        .position(x: CGFloat(layout.referenceX), y: barY)
                }
            }
        }
        .frame(height: arrowHeight + barHeight)
    }
}
