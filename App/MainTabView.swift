import SwiftUI
import SwiftData

struct MainTabView: View {
    private enum Tab: Hashable { case calculator, history, settings }
    @State private var selectedTab: Tab = .calculator
    @State private var model = CalculatorViewModel()
    @Environment(\.modelContext) private var context
    @State private var storageError = false
    let persistentStorageAvailable: Bool

    @AppStorage("appearance") private var appearance = Appearance.automatic.rawValue
    @AppStorage("numberStyle") private var style = NumberStyle.chilean.rawValue
    @AppStorage("decimalPlaces") private var decimals = 2
    @AppStorage("usesGrouping") private var grouping = true
    @AppStorage("hapticsEnabled") private var haptics = true
    @AppStorage("historyEnabled") private var historyEnabled = true
    @AppStorage("quickPercentages") private var quickData = Data()

    private struct Preferences: Equatable {
        let style: NumberStyle
        let decimals: Int
        let grouping: Bool
        let haptics: Bool
        let quick: [Decimal]
    }

    private var preferences: Preferences {
        .init(style: NumberStyle(rawValue: style) ?? .chilean, decimals: min(max(decimals, 0), 12),
              grouping: grouping, haptics: haptics, quick: QuickPercentagesPolicy.decode(quickData))
    }

    private var recorder: (() -> Bool)? {
        guard historyEnabled && persistentStorageAvailable else { return nil }
        return { record() }
    }

    private var calculatorTab: some View {
        CalculatorView(model: model, onRecord: recorder)
            .tabItem { Label("Calcular", systemImage: "percent") }
            .tag(Tab.calculator)
    }

    private var historyTab: some View {
        HistoryView(numberStyle: preferences.style, decimals: preferences.decimals, grouping: grouping,
                    recordingEnabled: historyEnabled && persistentStorageAvailable,
                    storageAvailable: persistentStorageAvailable) { snapshot in
            model.restore(snapshot)
            selectedTab = .calculator
        }
        .tabItem { Label("Historial", systemImage: "clock.arrow.circlepath") }
        .tag(Tab.history)
    }

    private var settingsTab: some View {
        SettingsView(appearance: $appearance, style: $style, decimals: $decimals, grouping: $grouping,
                     haptics: $haptics, historyEnabled: $historyEnabled, quickData: $quickData,
                     storageAvailable: persistentStorageAvailable)
            .tabItem { Label("Ajustes", systemImage: "gearshape") }
            .tag(Tab.settings)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            calculatorTab
            historyTab
            settingsTab
        }
        .tint(AppPalette.accent)
        .preferredColorScheme((Appearance(rawValue: appearance) ?? .automatic).scheme)
        .onChange(of: preferences, initial: true) { _, updated in
            model.applyPreferences(style: updated.style, decimals: updated.decimals,
                                   grouping: updated.grouping, haptics: updated.haptics, quick: updated.quick)
        }
        .alert("No se pudo guardar el cálculo", isPresented: $storageError) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text("El cálculo sigue disponible. Intenta guardarlo nuevamente.")
        }
    }

    private func record() -> Bool {
        guard historyEnabled, persistentStorageAvailable, let snapshot = model.snapshot else { return false }
        do {
            return try HistoryStore.record(snapshot, enabled: historyEnabled, context: context) != nil
        } catch {
            storageError = true
            return false
        }
    }
}
