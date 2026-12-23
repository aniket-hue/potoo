import SwiftUI

// Every screen is built from these parts. Sizes come from Space, Size and Radius in Tokens.swift.

extension View {
    /// Bordered fill for controls and cards.
    func control(radius: CGFloat = Radius.control, fill: Color = .control, stroke: Color = .border) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(stroke, lineWidth: 1))
    }

    /// Card that clips its content: diffs, comments, commit lists, code.
    func card(_ fill: Color = .rail) -> some View {
        background(fill).clipShape(RoundedRectangle(cornerRadius: Radius.card))
            .overlay(RoundedRectangle(cornerRadius: Radius.card).strokeBorder(Color.border, lineWidth: 1))
    }

    /// Text input look, with an accent outline while focused.
    func inputChrome(focused: Bool = false) -> some View {
        var stroke = Color.border
        if focused { stroke = .studioAccent }
        return padding(.horizontal, Space.s).frame(minHeight: Size.control)
            .control(fill: .lowest, stroke: stroke)
    }

    /// Tells VoiceOver which choice is the current one.
    func selectedTrait(_ isSelected: Bool) -> some View {
        var traits: AccessibilityTraits = []
        if isSelected { traits = .isSelected }
        return accessibilityAddTraits(traits)
    }

    func dropdownChrome(fill: Color = .popover) -> some View {
        font(.label).modifier(Glass(shape: RoundedRectangle(cornerRadius: Radius.card), tint: fill))
    }

    /// One file or page in a tab strip. The active one is a soft raised pill.
    func tabChrome(active: Bool, in track: Namespace.ID) -> some View {
        padding(.leading, Space.m)
            .padding(.trailing, Space.s)
            .frame(height: Size.control)
            .background {
                if active {
                    RoundedRectangle(cornerRadius: Radius.control)
                        .fill(Color.highest)
                        .matchedGeometryEffect(
                            id: "tab",
                            in: track
                        )
                }
            }
    }

    /// A 1pt divider on one edge.
    @ViewBuilder func edge(_ side: Edge, _ color: Color = .border) -> some View {
        switch side {
        case .top: overlay(alignment: .top) { color.frame(height: 1) }
        case .bottom: overlay(alignment: .bottom) { color.frame(height: 1) }
        case .leading: overlay(alignment: .leading) { color.frame(width: 1) }
        case .trailing: overlay(alignment: .trailing) { color.frame(width: 1) }
        }
    }

    /// The bar above a file, a tab strip or a panel.
    func toolbarChrome(_ fill: Color = .canvas) -> some View {
        padding(.horizontal, Space.l).frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Size.bar)
            .background(fill)
            .edge(.bottom)
    }

    /// Out of sight and out of reach, but alive, so its keyboard shortcuts still work.
    func covered(_ hidden: Bool) -> some View {
        var opacity = 1.0
        if hidden { opacity = 0 }
        return self.opacity(opacity)
            .allowsHitTesting(!hidden)
            .accessibilityHidden(hidden)
    }
}
