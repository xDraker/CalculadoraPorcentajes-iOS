import Foundation
import SwiftData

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

/// Decoded, value-only rows: SwiftUI can re-render without decoding JSON or
/// retaining old model instances after a page changes or a record is deleted.
struct HistoryRowData: Identifiable, Sendable {
    let id: UUID
    let createdAt: Date
    let snapshot: CalculationSnapshot?
    let isFavorite: Bool
}

struct HistoryPage: Sendable {
    static let size = 50

    let index: Int
    let total: Int
    let containsAnyHistory: Bool
    let rows: [HistoryRowData]

    var lastIndex: Int { total > 0 ? (total - 1) / Self.size : 0 }
    var hasPrevious: Bool { index > 0 }
    var hasNext: Bool { index < lastIndex }
}

enum HistoryStoreError: LocalizedError {
    case recordNotFound

    var errorDescription: String? {
        "El cálculo ya no está guardado."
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
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.createdAt, order: .reverse), SortDescriptor(\.id, order: .reverse)])
        descriptor.fetchLimit = 1
        if let last = try context.fetch(descriptor).first, last.snapshot == snapshot { return last }
        let entry = try HistoryEntry(snapshot: snapshot)
        context.insert(entry)
        try save(context)
        return entry
    }

    /// Only materialize the requested page. The count and favorites predicate
    /// run in the store, and a stable tie-breaker prevents equal timestamps
    /// from moving between pages. No saved history is pruned.
    static func page(index requestedIndex: Int, favorites: Bool,
                     context: ModelContext) throws -> HistoryPage {
        let predicate: Predicate<HistoryEntry>? = favorites ? #Predicate<HistoryEntry> { $0.isFavorite } : nil
        let count = try context.fetchCount(FetchDescriptor<HistoryEntry>(predicate: predicate))
        let containsAnyHistory: Bool
        if favorites && count == 0 {
            containsAnyHistory = try context.fetchCount(FetchDescriptor<HistoryEntry>()) > 0
        } else {
            containsAnyHistory = count > 0
        }

        // Clamp after deletion, changing the filter or restoring a smaller store.
        let lastIndex = count > 0 ? (count - 1) / HistoryPage.size : 0
        let index = min(max(requestedIndex, 0), lastIndex)
        var descriptor = FetchDescriptor<HistoryEntry>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.createdAt, order: .reverse), SortDescriptor(\.id, order: .reverse)]
        )
        descriptor.fetchLimit = HistoryPage.size
        descriptor.fetchOffset = index * HistoryPage.size
        let rows = try context.fetch(descriptor).map { entry in
            HistoryRowData(id: entry.id, createdAt: entry.createdAt,
                           snapshot: entry.snapshot, isFavorite: entry.isFavorite)
        }
        return HistoryPage(index: index, total: count, containsAnyHistory: containsAnyHistory, rows: rows)
    }

    static func toggleFavorite(id: UUID, context: ModelContext) throws {
        try toggleFavorite(entry(withID: id, context: context), context: context)
    }

    static func delete(id: UUID, context: ModelContext) throws {
        try delete(entry(withID: id, context: context), context: context)
    }

    /// Fetch only the selected record again; pages hold immutable value rows so
    /// stale cells cannot retain or access a deleted SwiftData object.
    private static func entry(withID id: UUID, context: ModelContext) throws -> HistoryEntry {
        var descriptor = FetchDescriptor<HistoryEntry>(predicate: #Predicate<HistoryEntry> { $0.id == id })
        descriptor.fetchLimit = 1
        guard let entry = try context.fetch(descriptor).first else {
            throw HistoryStoreError.recordNotFound
        }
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
        try context.delete(model: HistoryEntry.self)
        try save(context)
    }

    private static func save(_ context: ModelContext) throws {
        do { try context.save() }
        catch { context.rollback(); throw error }
    }
}
