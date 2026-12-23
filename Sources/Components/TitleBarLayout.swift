import SwiftUI

/// Title on the left, search in the middle, buttons on the right.
/// The search moves left, then shrinks, before the buttons would leave the window.
struct TitleBarLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 1080, height: Size.bar))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (title, search, buttons) = (subviews[0], subviews[1], subviews[2])
        let right = bounds.maxX - buttons.sizeThatFits(.unspecified).width
        let least = title.sizeThatFits(.zero).width
        let room = right - bounds.minX - least - Space.m * 2
        let width = search.sizeThatFits(ProposedViewSize(width: min(Size.search, max(0, room)), height: bounds.height))
            .width
        let x = max(bounds.minX + least + Space.m, min(bounds.midX - width / 2, right - Space.m - width))
        title.place(
            at: CGPoint(x: bounds.minX, y: bounds.midY),
            anchor: .leading,
            proposal: ProposedViewSize(width: x - Space.m - bounds.minX, height: bounds.height)
        )
        search.place(
            at: CGPoint(x: x, y: bounds.midY),
            anchor: .leading,
            proposal: ProposedViewSize(width: width, height: bounds.height)
        )
        buttons.place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .unspecified)
    }
}
