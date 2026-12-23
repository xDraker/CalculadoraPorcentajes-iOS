import Foundation
import SwiftData

struct CalculationSnapshot: Codable, Equatable, Sendable {
    let mode: CalculationMode
    let inputs: [Decimal]
    let result: CalculationResult
}

@Model
final class HistoryEntry {
    var id: UUID
    var createdAt: Date
    var snapshotData: Data
    var isFavorite: Bool

    init(snapshot: CalculationSnapshot) throws {
        id = UUID()
        createdAt = Date()
        snapshotData = try JSONEncoder().encode(snapshot)
        isFavorite = false
    }

    var snapshot: CalculationSnapshot? {
        try? JSONDecoder().decode(CalculationSnapshot.self, from: snapshotData)
    }
}

@MainActor
enum HistoryPersistence {
    static func container(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([HistoryEntry.self])
        let config = ModelConfiguration("Porcentajes", schema: schema,
                                        isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        if !inMemory {
            // First launch may not have an Application Support directory yet.
            // Keep SwiftData's original URL, creating only its parent.
            try FileManager.default.createDirectory(at: config.url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
        }
        let container = try ModelContainer(for: schema, configurations: [config])
        container.mainContext.autosaveEnabled = false
        return container
    }
}

@MainActor
enum HistoryStore {
    /// Saves only on an explicit action, not while typing. Consecutive identical
    /// calculations are reused (including favorite state).
    @discardableResult
    static func record(_ snapshot: CalculationSnapshot, enabled: Bool,
                       context: ModelContext) throws -> HistoryEntry? {
        guard enabled else { return nil }
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        if let last = try context.fetch(descriptor).first, last.snapshot == snapshot { return last }
        let entry = try HistoryEntry(snapshot: snapshot)
        context.insert(entry)
        try save(context)
        return entry
    }

    static func toggleFavorite(_ entry: HistoryEntry, context: ModelContext) throws {
        entry.isFavorite.toggle()
        try save(context)
    }

    static func delete(_ entry: HistoryEntry, context: ModelContext) throws {
        context.delete(entry)
        try save(context)
    }

    static func clear(context: ModelContext) throws {
        for entry in try context.fetch(FetchDescriptor<HistoryEntry>()) { context.delete(entry) }
        try save(context)
    }

    private static func save(_ context: ModelContext) throws {
        do { try context.save() }
        catch { context.rollback(); throw error }
    }
}
