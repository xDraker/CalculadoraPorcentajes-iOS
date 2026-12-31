import SwiftUI
import UIKit

enum AppPalette {
    // The copy action retains white text. Adapt its solid background so it
    // remains distinguishable from dark grouped surfaces as well as light ones.
    static var copyFillColor: UIColor {
        UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(red: 0.14, green: 0.41, blue: 0.74, alpha: 1)
            }
            return UIColor(red: 0, green: 0.26, blue: 0.60, alpha: 1)
        }
    }

    static var copyBackground: Color { Color(uiColor: copyFillColor) }

    /// Deeper blue on light surfaces; brighter blue for dark appearance.
    static var accentColor: UIColor {
        UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return traits.accessibilityContrast == .high
                    ? UIColor(red: 0.58, green: 0.80, blue: 1.0, alpha: 1)
                    : UIColor(red: 0.43, green: 0.70, blue: 1.0, alpha: 1)
            }
            return traits.accessibilityContrast == .high
                ? UIColor(red: 0, green: 0.20, blue: 0.52, alpha: 1)
                : UIColor(red: 0, green: 0.28, blue: 0.65, alpha: 1)
        }
    }

    static var accent: Color { Color(uiColor: accentColor) }

    // The ruler has an opaque fill and track, plus a separately labeled
    // reference mark. Its meaning is never dependent on a color alone.
    static var plotFill: Color { accent }
    static var plotTrack: Color { Color(uiColor: .systemGray5) }
    static var plotReferenceMark: Color { Color(uiColor: .systemBackground) }
}
