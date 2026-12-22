import SwiftUI

@main
struct PorcentajesApp: App {
    var body: some Scene {
        WindowGroup {
            CalculatorRootView()
                .environment(\.locale, AppConfiguration.defaultLocale)
        }
    }
}
