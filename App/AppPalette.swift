import SwiftUI
import UIKit

enum AppPalette {
    static let copyBackground = Color(red: 0, green: 0.26, blue: 0.60)

    /// Deeper blue on light surfaces; brighter blue for dark appearance.
    static var accent: Color {
        Color(uiColor: UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(red: 0.43, green: 0.70, blue: 1.0, alpha: 1.0)
            }
            return UIColor(red: 0.0, green: 0.28, blue: 0.65, alpha: 1.0)
        })
    }
}
