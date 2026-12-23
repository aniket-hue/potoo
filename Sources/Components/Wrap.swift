import SwiftUI

struct Wrap: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(subviews, width: proposal.width ?? 800, origin: nil)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        _ = layout(subviews, width: bounds.width, origin: bounds.origin)
    }

    private func layout(_ views: Subviews, width: CGFloat, origin: CGPoint?) -> CGSize {
        var x = CGFloat.zero, y = CGFloat.zero, height = CGFloat.zero
        for view in views {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                x = 0
                y += height + spacing
                height = 0
            }

            if let origin { view.place(at: CGPoint(x: x + origin.x, y: y + origin.y), proposal: .unspecified) }
            height = max(size.height, height)
            x += size.width + spacing
        }

        return CGSize(width: width, height: height + y)
    }
}
