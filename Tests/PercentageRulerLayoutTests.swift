import XCTest
@testable import Porcentajes

final class PercentageRulerLayoutTests: XCTestCase {
    func testArrowAtTrueFractionAndReferenceTick() {
        let fifth = PercentageRulerLayout(width: 324, markerFraction: 0.2, referenceFraction: 1)
        XCTAssertEqual(fifth.plotWidth, 300)
        XCTAssertEqual(fifth.markerX, 72, accuracy: 0.000001)
        XCTAssertEqual(fifth.fillWidth, 60, accuracy: 0.000001)
        XCTAssertEqual(fifth.referenceX, 312)
        let over = PercentageRulerLayout(width: 324, markerFraction: 1, referenceFraction: 0.8)
        XCTAssertEqual(over.markerX, 312)
        XCTAssertEqual(over.referenceX, 252, accuracy: 0.000001)
    }

    func testLabelsClampWithoutMovingZeroOrFullArrow() {
        let zero = PercentageRulerLayout(width: 324, markerFraction: 0, referenceFraction: 1)
        XCTAssertEqual(zero.markerX, 12)
        XCTAssertEqual(zero.labelCenter(labelWidth: 100), 50)
        let full = PercentageRulerLayout(width: 324, markerFraction: 1, referenceFraction: 1)
        XCTAssertEqual(full.markerX, 312)
        XCTAssertEqual(full.labelCenter(labelWidth: 100), 274)
        XCTAssertEqual(full.labelCenter(labelWidth: 1000), 162)
        XCTAssertEqual(PercentageRulerLayout(width: 0, markerFraction: 1, referenceFraction: 1).markerX, 0)
    }
}
