import Foundation

struct CalculationSnapshot: Codable, Equatable, Sendable {
    let mode: CalculationMode
    let inputs: [Decimal]
    let result: CalculationResult
}
