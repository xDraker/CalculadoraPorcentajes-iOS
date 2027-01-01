import Foundation
import SwiftData
import XCTest
@testable import Porcentajes

final class StorageResilienceTests: XCTestCase {
    @MainActor
    func testPrimaryStorePreventsFallback() throws {
        let primary = try HistoryPersistence.container(inMemory: true)
        var calls = 0
        let state = HistoryStartup<ModelContainer>.open(primary: { primary }, fallback: {
            calls += 1
            throw CocoaError(.fileReadUnknown)
        })
        XCTAssertTrue(state.container === primary)
        XCTAssertTrue(state.storageAvailable)
        XCTAssertEqual(calls, 0)
    }

    @MainActor
    func testPersistentFailureKeepsAnInMemoryContainerWithoutClaimingPersistence() throws {
        let memory = try HistoryPersistence.container(inMemory: true)
        let state = HistoryStartup<ModelContainer>.open(primary: {
            throw CocoaError(.fileReadUnknown)
        }, fallback: { memory })
        XCTAssertTrue(state.container === memory)
        XCTAssertFalse(state.storageAvailable)
        let result = try PercentageCalculator.calculate(.percentOf, inputs: [200, 19])
        XCTAssertEqual(result.value, 38)
    }

    @MainActor
    func testTotalStorageFailureLeavesCalculationEngineAvailable() throws {
        let state = HistoryStartup<ModelContainer>.open(primary: {
            throw CocoaError(.fileReadUnknown)
        }, fallback: {
            throw CocoaError(.fileReadUnknown)
        })
        XCTAssertNil(state.container)
        XCTAssertFalse(state.storageAvailable)
        XCTAssertEqual(try PercentageCalculator.calculate(.equivalence, inputs: [120, 40, 60]).value, 180)
    }
}
