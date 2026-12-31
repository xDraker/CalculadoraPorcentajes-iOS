import Foundation
import SwiftData
import XCTest
@testable import Porcentajes

final class HistoryTests: XCTestCase {
    private func snapshot() throws -> CalculationSnapshot {
        let inputs: [Decimal] = [100_000, 90_000]
        return .init(mode: .ratio, inputs: inputs, result: try PercentageCalculator.calculate(.ratio, inputs: inputs))
    }

    @MainActor
    func testRecordDeduplicateFavoriteDeleteAndDisable() throws {
        let container = try HistoryPersistence.container(inMemory: true)
        let context = container.mainContext
        let value = try snapshot()
        XCTAssertNil(try HistoryStore.record(value, enabled: false, context: context))
        let saved = try XCTUnwrap(try HistoryStore.record(value, enabled: true, context: context))
        let repeated = try XCTUnwrap(try HistoryStore.record(value, enabled: true, context: context))
        XCTAssertEqual(saved.id, repeated.id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 1)
        try HistoryStore.toggleFavorite(saved, context: context)
        XCTAssertTrue(saved.isFavorite)
        XCTAssertEqual(saved.snapshot, value)
        try HistoryStore.delete(saved, context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 0)
        _ = try HistoryStore.record(value, enabled: true, context: context)
        try HistoryStore.clear(context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 0)
    }

    @MainActor
    func testDiskPersistenceAndDecimalPrecision() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.store")
        let schema = Schema([HistoryEntry.self])
        let config = ModelConfiguration("Test", schema: schema, url: url, cloudKitDatabase: .none)
        let magnitude = try DecimalInput.parse("123456789012345678901234567890,125")
        let values: [Decimal] = [magnitude, 100]
        let value = CalculationSnapshot(mode: .percentOf, inputs: values,
                                        result: try PercentageCalculator.calculate(.percentOf, inputs: values))
        do {
            let container = try ModelContainer(for: schema, configurations: [config])
            let entry = try XCTUnwrap(try HistoryStore.record(value, enabled: true, context: container.mainContext))
            try HistoryStore.toggleFavorite(entry, context: container.mainContext)
        }
        let reopened = try ModelContainer(for: schema, configurations: [config])
        let saved = try XCTUnwrap(try reopened.mainContext.fetch(FetchDescriptor<HistoryEntry>()).first)
        XCTAssertEqual(saved.snapshot, value)
        XCTAssertTrue(saved.isFavorite)
    }

    @MainActor
    func testRestoreAndSeparatorsPreserveValues() throws {
        let model = CalculatorViewModel()
        model.restore(try snapshot())
        XCTAssertEqual(model.resultText, "90%")
        model.applyPreferences(style: .international, decimals: 4, grouping: false, haptics: false, quick: [19, 90])
        XCTAssertEqual(model.resultText, "90%")
        XCTAssertEqual(model.snapshot?.inputs, [100_000, 90_000])
        XCTAssertEqual(model.quickPercentages, [19, 90])
        model.updateInput("1,234.5", at: 0)
        model.applyPreferences(style: .chilean, decimals: 2, grouping: true, haptics: true, quick: [5])
        XCTAssertEqual(model.inputs[0], "1234,5")
        XCTAssertEqual(model.snapshot?.inputs.first, try DecimalInput.parse("1234,5"))
    }

    func testQuickPercentagePolicy() throws {
        let values = try QuickPercentagesPolicy.parse("5; 19; 19; 12,5", style: .chilean)
        XCTAssertEqual(values, [5, 19, try DecimalInput.parse("12,5")])
        XCTAssertEqual(QuickPercentagesPolicy.decode(QuickPercentagesPolicy.encode(values)), values)
        XCTAssertEqual(QuickPercentagesPolicy.decode(Data()), QuickPercentagesPolicy.defaults)
        XCTAssertThrowsError(try QuickPercentagesPolicy.parse("5; falso", style: .chilean))
    }

    @MainActor
    func testPagesWithEqualTimestampsAreBoundedAndDoNotLoseRecords() throws {
        let container = try HistoryPersistence.container(inMemory: true)
        let context = container.mainContext
        let value = try snapshot()
        let date = Date(timeIntervalSince1970: 1_000)
        var allIDs: Set<UUID> = []
        var favoriteIDs: Set<UUID> = []
        for index in 0..<103 {
            let entry = try HistoryEntry(snapshot: value)
            entry.createdAt = date // Force ties at both page boundaries.
            entry.isFavorite = index.isMultiple(of: 2)
            context.insert(entry)
            allIDs.insert(entry.id)
            if entry.isFavorite { favoriteIDs.insert(entry.id) }
        }
        try context.save()

        let first = try HistoryStore.page(index: 0, favorites: false, context: context)
        let second = try HistoryStore.page(index: 1, favorites: false, context: context)
        let last = try HistoryStore.page(index: 10, favorites: false, context: context)
        XCTAssertEqual(first.rows.count, 50)
        XCTAssertEqual(second.rows.count, 50)
        XCTAssertEqual(last.rows.count, 3)
        XCTAssertEqual(last.index, 2)
        XCTAssertEqual(first.total, 103)
        XCTAssertTrue(first.hasNext)
        XCTAssertFalse(first.hasPrevious)
        XCTAssertFalse(last.hasNext)
        XCTAssertTrue(last.hasPrevious)
        let visibleIDs = (first.rows + second.rows + last.rows).map(\.id)
        XCTAssertEqual(visibleIDs.count, allIDs.count)
        XCTAssertEqual(Set(visibleIDs), allIDs)
        XCTAssertEqual(visibleIDs, allIDs.sorted(by: >))
        XCTAssertEqual(try HistoryStore.page(index: 1, favorites: false, context: context).rows.map(\.id),
                       second.rows.map(\.id))
        XCTAssertTrue(first.rows.allSatisfy { $0.snapshot == value })
        XCTAssertEqual(try HistoryStore.page(index: -1, favorites: false, context: context).index, 0)

        let favoriteFirst = try HistoryStore.page(index: 0, favorites: true, context: context)
        let favoriteLast = try HistoryStore.page(index: 1, favorites: true, context: context)
        XCTAssertEqual(favoriteFirst.total, 52)
        XCTAssertEqual(favoriteFirst.rows.count, 50)
        XCTAssertEqual(favoriteLast.rows.count, 2)
        XCTAssertTrue((favoriteFirst.rows + favoriteLast.rows).allSatisfy(\.isFavorite))
        XCTAssertEqual(Set((favoriteFirst.rows + favoriteLast.rows).map(\.id)), favoriteIDs)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 103)
    }

    @MainActor
    func testPageClampsAfterUnfavoritingAndDeleting() throws {
        let container = try HistoryPersistence.container(inMemory: true)
        let context = container.mainContext
        let value = try snapshot()
        for index in 0..<51 {
            let entry = try HistoryEntry(snapshot: value)
            entry.createdAt = Date(timeIntervalSince1970: Double(index))
            entry.isFavorite = true
            context.insert(entry)
        }
        try context.save()

        let last = try HistoryStore.page(index: 1, favorites: true, context: context)
        let lastID = try XCTUnwrap(last.rows.first?.id)
        XCTAssertEqual(last.rows.count, 1)
        try HistoryStore.toggleFavorite(id: lastID, context: context)
        let favorites = try HistoryStore.page(index: 1, favorites: true, context: context)
        XCTAssertEqual(favorites.index, 0)
        XCTAssertFalse(favorites.hasNext)
        XCTAssertEqual(favorites.total, 50)
        XCTAssertEqual(try HistoryStore.page(index: 1, favorites: false, context: context).rows.first?.id, lastID)

        try HistoryStore.delete(id: lastID, context: context)
        XCTAssertThrowsError(try HistoryStore.toggleFavorite(id: lastID, context: context)) {
            XCTAssertTrue($0 is HistoryStoreError)
        }
        let remaining = try HistoryStore.page(index: 1, favorites: false, context: context)
        XCTAssertEqual(remaining.index, 0)
        XCTAssertEqual(remaining.total, 50)
        XCTAssertTrue(remaining.rows.allSatisfy(\.isFavorite))

        try HistoryStore.clear(context: context)
        let empty = try HistoryStore.page(index: 2, favorites: true, context: context)
        XCTAssertEqual(empty.index, 0)
        XCTAssertEqual(empty.total, 0)
        XCTAssertFalse(empty.containsAnyHistory)
        XCTAssertTrue(empty.rows.isEmpty)
    }

    @MainActor
    func testEmptyFavoritesDoesNotDisableClearAndCorruptRowsRemainVisible() throws {
        let container = try HistoryPersistence.container(inMemory: true)
        let context = container.mainContext
        let value = try snapshot()
        let valid = try HistoryEntry(snapshot: value)
        let corrupted = try HistoryEntry(snapshot: value)
        corrupted.snapshotData = Data([0xFF])
        context.insert(valid)
        context.insert(corrupted)
        try context.save()

        let favorites = try HistoryStore.page(index: 0, favorites: true, context: context)
        XCTAssertTrue(favorites.containsAnyHistory)
        XCTAssertEqual(favorites.total, 0)
        let rows = try HistoryStore.page(index: 0, favorites: false, context: context).rows
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows.first { $0.id == valid.id }?.snapshot, value)
        XCTAssertNil(rows.first { $0.id == corrupted.id }?.snapshot)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 2)

        try HistoryStore.delete(id: corrupted.id, context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), 1)
    }

    /// Disk-backed fixture, committed in small independent batches. The measured
    /// context never materializes the objects used to seed the database.
    @MainActor
    private func withLargeHistory(count: Int, _ run: (ModelContext) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let schema = Schema([HistoryEntry.self])
        let config = ModelConfiguration("HistoryBenchmark", schema: schema,
                                        url: directory.appendingPathComponent("history.store"), cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let value = try snapshot()
        for start in stride(from: 0, to: count, by: 500) {
            let context = ModelContext(container)
            context.autosaveEnabled = false
            for index in start..<min(count, start + 500) {
                let entry = try HistoryEntry(snapshot: value)
                entry.createdAt = Date(timeIntervalSince1970: Double(index))
                entry.isFavorite = index.isMultiple(of: 4)
                context.insert(entry)
            }
            try context.save()
        }
        try run(ModelContext(container))
    }

    @MainActor
    func testHistoryPagesAtThousandAndTenThousandRecords() throws {
        for count in [1_000, 10_000] {
            try withLargeHistory(count: count) { context in
                let first = try HistoryStore.page(index: 0, favorites: false, context: context)
                let middle = try HistoryStore.page(index: count / HistoryPage.size / 2, favorites: false, context: context)
                let last = try HistoryStore.page(index: Int.max, favorites: false, context: context)
                XCTAssertEqual(first.total, count)
                for page in [first, middle, last] {
                    XCTAssertEqual(page.rows.count, HistoryPage.size)
                    XCTAssertTrue(page.rows.allSatisfy { $0.snapshot != nil })
                }
                XCTAssertEqual(first.rows.first?.createdAt, Date(timeIntervalSince1970: Double(count - 1)))
                XCTAssertEqual(last.rows.last?.createdAt, Date(timeIntervalSince1970: 0))
                XCTAssertTrue(Set(first.rows.map(\.id)).isDisjoint(with: last.rows.map(\.id)))
                let favorites = try HistoryStore.page(index: Int.max, favorites: true, context: context)
                XCTAssertEqual(favorites.total, count / 4)
                XCTAssertLessThanOrEqual(favorites.rows.count, HistoryPage.size)
                XCTAssertTrue(favorites.rows.allSatisfy(\.isFavorite))
                XCTAssertEqual(try context.fetchCount(FetchDescriptor<HistoryEntry>()), count)
            }
        }
    }

    @MainActor
    func testPagedHistoryPerformanceWithConfiguredSize() throws {
        // Optional instrumented benchmark. Set the desired synthetic size
        // deliberately in the Xcode Test action before measuring.
        let count = Int(ProcessInfo.processInfo.environment["PORCENTAJES_HISTORY_STRESS"] ?? "") ?? 0
        try XCTSkipUnless([1_000, 10_000, 50_000].contains(count),
                          "Activar PORCENTAJES_HISTORY_STRESS=1000, 10000 o 50000 para medir el historial.")
        try withLargeHistory(count: count) { context in
            let options = XCTMeasureOptions()
            options.iterationCount = 3
            measure(metrics: [XCTClockMetric(), XCTMemoryMetric()], options: options) {
                do {
                    for index in [0, count / HistoryPage.size / 2, count / HistoryPage.size - 1] {
                        let page = try HistoryStore.page(index: index, favorites: false, context: context)
                        XCTAssertEqual(page.total, count)
                        XCTAssertEqual(page.rows.count, HistoryPage.size)
                    }
                    let favorites = try HistoryStore.page(index: Int.max, favorites: true, context: context)
                    XCTAssertEqual(favorites.total, count / 4)
                    XCTAssertEqual(favorites.rows.count, HistoryPage.size)
                    XCTAssertTrue(favorites.rows.allSatisfy(\.isFavorite))
                } catch {
                    XCTFail("No se pudo cargar una página del historial: \(error)")
                }
            }
        }
    }
}
