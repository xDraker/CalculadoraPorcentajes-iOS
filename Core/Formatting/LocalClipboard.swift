import UIKit

/// A copy initiated by the user stays on this device.
@MainActor
enum LocalClipboard {
    static func copy(_ value: String, to pasteboard: UIPasteboard = .general) {
        pasteboard.setItems([["public.utf8-plain-text": value]], options: [.localOnly: true])
    }
}
