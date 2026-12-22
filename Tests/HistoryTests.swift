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
}
