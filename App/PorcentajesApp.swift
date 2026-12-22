import SwiftUI

@main
struct PorcentajesApp: App {
    var body: some Scene {
        WindowGroup {
            CalculatorPlaceholderView()
                .environment(\.locale, AppConfiguration.defaultLocale)
        }
    }
}
