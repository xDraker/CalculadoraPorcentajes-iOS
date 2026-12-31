import SwiftUI
import SwiftData
import Foundation

@main
struct PorcentajesApp: App {
    private let container: ModelContainer?
    private let storageAvailable: Bool

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let testing = arguments.contains("--ui-testing")
        // Fault injection is only available in Debug UI tests. Production
        // always attempts to open the real store and retains its data on failure.
        #if DEBUG
        let failBoth = testing && arguments.contains("--ui-testing-no-storage")
        let failPrimary = failBoth || (testing && arguments.contains("--ui-testing-storage-failure"))
        #else
        let failBoth = false
        let failPrimary = false
        #endif
        let state = HistoryStartup<ModelContainer>.open(primary: {
            if failPrimary { throw CocoaError(.fileReadUnknown) }
            return try HistoryPersistence.container(inMemory: testing)
        }, fallback: {
            if failBoth { throw CocoaError(.fileReadUnknown) }
            return try HistoryPersistence.container(inMemory: true)
        })
        container = state.container
        storageAvailable = state.storageAvailable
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
