import SwiftUI

extension View {
    func dropdownAnchor(_ id: String) -> some View {
        anchorPreference(key: DropdownAnchors.self, value: .bounds) { [id: $0] }
    }

    /// Draws the open dropdown over this screen, growing out of its anchor. A click outside or Esc closes it.
    func dropdownLayer<Menu: View>(
        _ open: String?,
        trailing: Bool = false,
        close: @escaping () -> Void,
        @ViewBuilder menu: @escaping (String) -> Menu
    ) -> some View {
        overlayPreferenceValue(DropdownAnchors.self) { anchors in
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    if let open, let anchor = anchors[open] {
                        let frame = proxy[anchor]
                        let origin = dropdownOrigin(frame, trailing: trailing, in: proxy.size)
                        Color.black.opacity(0.001).onTapGesture(perform: close)
                            .background { Button("", action: close).keyboardShortcut(.cancelAction).opacity(0) }
                        DropdownPlacement(anchor: frame, trailing: trailing) { menu(open) }
                            .id(open)
                            .transition(.scale(scale: 0.96, anchor: origin).combined(with: .opacity))
                    }
                }.animation(Motion.quick, value: open)
            }
        }
    }
}

/// The corner of the anchor a dropdown grows out of, as a share of the screen.
private func dropdownOrigin(_ anchor: CGRect, trailing: Bool, in size: CGSize) -> UnitPoint {
    var x = anchor.minX
    if trailing { x = anchor.maxX }
    return UnitPoint(x: x / max(1, size.width), y: anchor.maxY / max(1, size.height))
}

/// Where each dropdown hangs from, by id, so one layer at the window root can draw it.
struct DropdownAnchors: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] { [:] }

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// Puts a dropdown under its anchor, or above it when there is no room below, kept inside the window.
struct DropdownPlacement: Layout {
    let anchor: CGRect
    let trailing: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        let size = view.sizeThatFits(.unspecified)
        var x = anchor.minX
        if trailing { x = anchor.maxX - size.width }
        x = min(max(8, x), bounds.width - size.width - 8)
        var y = anchor.maxY + Space.xs
        let fitsBelow = y + size.height <= bounds.height - 8
        if !fitsBelow { y = max(8, anchor.minY - Space.xs - size.height) }
        view.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: .unspecified)
    }
}
