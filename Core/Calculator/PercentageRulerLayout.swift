import Foundation

/// Drawing coordinates, independent of SwiftUI. The arrow stays on the exact
/// quantity; only its text is clamped into the available viewport.
struct PercentageRulerLayout: Equatable {
    let width: Double
    let markerFraction: Double
    let referenceFraction: Double

    var inset: Double { min(12, max(0, width) / 4) }
    var plotWidth: Double { max(0, width - 2 * inset) }
    var markerX: Double { inset + plotWidth * min(max(markerFraction, 0), 1) }
    var referenceX: Double { inset + plotWidth * min(max(referenceFraction, 0), 1) }
    var fillWidth: Double { markerX - inset }

    func labelCenter(labelWidth: Double) -> Double {
        let half = min(max(0, width), max(0, labelWidth)) / 2
        return min(max(markerX, half), max(half, width - half))
    }
}
