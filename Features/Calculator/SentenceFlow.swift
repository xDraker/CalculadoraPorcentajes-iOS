import SwiftUI

/// Wrap a sentence without changing the identity or focus of its TextFields.
/// Every line is measured at the available width; a long text token can
/// wrap internally and a numeric field keeps its native horizontal editing.
struct SentenceFlow: Layout {
    var spacing: CGFloat = 6

    private struct Positioned {
        let index: Int
        let size: CGSize
        let origin: CGPoint
    }

    private func positions(width: CGFloat, subviews: Subviews) -> (items: [Positioned], size: CGSize) {
        let limit = max(width, 1)
        var items: [Positioned] = []
        var row: [(index: Int, size: CGSize, x: CGFloat)] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        func finishRow() {
            guard !row.isEmpty else { return }
            for item in row {
                items.append(Positioned(index: item.index, size: item.size,
                                        origin: CGPoint(x: item.x, y: y + (rowHeight - item.size.height) / 2)))
            }
            y += rowHeight + spacing
            row.removeAll(keepingCapacity: true)
            x = 0
            rowHeight = 0
        }

        for (index, subview) in subviews.enumerated() {
            let natural = subview.sizeThatFits(.unspecified)
            let size = natural.width <= limit ? natural :
                subview.sizeThatFits(ProposedViewSize(width: limit, height: nil))
            if !row.isEmpty && x + size.width > limit { finishRow() }
            row.append((index, size, x))
            usedWidth = max(usedWidth, x + size.width)
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        finishRow()
        return (items, CGSize(width: usedWidth, height: max(0, y - spacing)))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ??
            subviews.reduce(CGFloat.zero) { $0 + $1.sizeThatFits(.unspecified).width + spacing }
        let measured = positions(width: width, subviews: subviews)
        return CGSize(width: proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? measured.size.width,
                      height: measured.size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let measured = positions(width: bounds.width, subviews: subviews)
        for item in measured.items {
            subviews[item.index].place(at: CGPoint(x: bounds.minX + item.origin.x, y: bounds.minY + item.origin.y),
                                       anchor: .topLeading, proposal: ProposedViewSize(width: item.size.width, height: item.size.height))
        }
    }
}
