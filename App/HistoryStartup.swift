/// Resolves the storage state once at launch. A failed persistent store is
/// never presented as working persistence, even if an in-memory fallback opens.
@MainActor
struct HistoryStartup<Container> {
    let container: Container?
    let storageAvailable: Bool

    static func open(primary: () throws -> Container,
                     fallback: () throws -> Container) -> Self {
        if let container = try? primary() {
            return .init(container: container, storageAvailable: true)
        }
        return .init(container: try? fallback(), storageAvailable: false)
    }
}
