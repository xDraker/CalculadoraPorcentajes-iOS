import UIKit
import XCTest
@testable import Porcentajes

final class ClipboardTests: XCTestCase {
    @MainActor
    func testCopiesExactChileanTextToIsolatedPasteboard() throws {
        let name = UIPasteboard.Name(rawValue: "porcentajes-test-" + UUID().uuidString)
        let clipboard = try XCTUnwrap(UIPasteboard(name: name, create: true))
        defer { UIPasteboard.remove(withName: name) }
        LocalClipboard.copy("10.000,25", to: clipboard)
        XCTAssertEqual(clipboard.string, "10.000,25")
        LocalClipboard.copy("90%", to: clipboard)
        XCTAssertEqual(clipboard.string, "90%")
    }
}
