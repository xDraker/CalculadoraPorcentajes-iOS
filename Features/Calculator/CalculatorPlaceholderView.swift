import SwiftUI

/// Pantalla provisional hasta que se incorpore el motor de cálculo.
struct CalculatorPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Calculadora en preparación",
                systemImage: "percent",
                description: Text("Los cálculos se incorporarán en las próximas etapas.")
            )
            .navigationTitle(AppConfiguration.displayName)
        }
    }
}
