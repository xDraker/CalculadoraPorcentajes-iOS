import Foundation
import UIKit
import XCTest
@testable import Porcentajes

final class AppPaletteTests: XCTestCase {
    @MainActor
    func testTextAndGraphContrastInBothSystemAppearances() throws {
        for style in [UIUserInterfaceStyle.light, .dark] {
            for increasedContrast in [UIAccessibilityContrast.normal, .high] {
                let traits = UITraitCollection(traitsFrom: [
                    UITraitCollection(userInterfaceStyle: style),
                    UITraitCollection(accessibilityContrast: increasedContrast)
                ])
                let accent = AppPalette.accentColor.resolvedColor(with: traits)
                let copy = AppPalette.copyFillColor.resolvedColor(with: traits)
                let panel = UIColor.secondarySystemGroupedBackground.resolvedColor(with: traits)
                let track = UIColor.systemGray5.resolvedColor(with: traits)
                let marker = UIColor.systemBackground.resolvedColor(with: traits)
                XCTAssertGreaterThanOrEqual(try contrast(accent, panel), 4.5)
                XCTAssertGreaterThanOrEqual(try contrast(.white, copy), 4.5)
                XCTAssertGreaterThanOrEqual(try contrast(accent, track), 3)
                XCTAssertGreaterThanOrEqual(try contrast(accent, marker), 3)
            }
        }
    }

    @MainActor
    private func contrast(_ first: UIColor, _ second: UIColor) throws -> Double {
        let a = try luminance(first), b = try luminance(second)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @MainActor
    private func luminance(_ color: UIColor) throws -> Double {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        XCTAssertTrue(color.getRed(&red, green: &green, blue: &blue, alpha: &alpha),
                      "Se necesita un color expresable en sRGB para verificar el contraste.")
        XCTAssertGreaterThanOrEqual(alpha, 0.999)
        func linear(_ component: CGFloat) -> Double {
            let c = Double(component)
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}
