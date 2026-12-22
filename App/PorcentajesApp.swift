import SwiftUI
import SwiftData

@main
struct PorcentajesApp: App {
    private let container: ModelContainer?
    private let storageAvailable: Bool

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        if let persistent = try? HistoryPersistence.container(inMemory: testing) {
            container = persistent
            storageAvailable = true
        } else {
            // Keep calculating even when the local persistent store cannot open.
            container = try? HistoryPersistence.container(inMemory: true)
            storageAvailable = false
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                MainTabView(persistentStorageAvailable: storageAvailable)
                    .modelContainer(container)
                    .environment(\.locale, AppConfiguration.defaultLocale)
            } else {
                VStack(spacing: 0) {
                    Text("Historial local no disponible")
                        .font(.caption)
                        .padding(8)
                    CalculatorRootView()
                }
                .environment(\.locale, AppConfiguration.defaultLocale)
            }
        }
    }
}
