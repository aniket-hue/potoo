import SwiftUI

/// A theme drawn in its own colors: sidebar, a line of code, and an added and a removed line.
struct ThemeCard: View {
    let theme: Theme
    let dark: Bool
    @ViewState private var hovered = false

    private var selected: Bool { ThemeStore.shared.theme.id == theme.id }

    private var colors: Scheme {
        if dark { return theme.dark }
        return theme.light
    }

    private var outline: Color {
        if selected { return .studioAccent }
        return .border
    }

    private var outlineWidth: CGFloat {
        if selected { return 2 }
        return 1
    }

    var body: some View {
        Button {
            ThemeStore.shared.theme = theme
        } label: {
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        line(colors.accent, 22)
                        line(colors.muted, 28)
                        line(colors.muted, 18)
                    }
                    .padding(Space.s)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(Color(hex: colors.raised(0.06)))
                    VStack(alignment: .leading, spacing: 0) {
                        code([(colors.purple, 20), (colors.text, 34)], colors.lowest)
                        code([(colors.accent, 26), (colors.green, 40)], colors.tint(colors.addedTint, 0.2))
                        code([(colors.cyan, 18), (colors.red, 30)], colors.tint(colors.red, 0.2))
                        code([(colors.orange, 14), (colors.text, 24)], colors.lowest)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(hex: colors.lowest))
                }
                .frame(height: 80)
                .clipShape(RoundedRectangle(cornerRadius: Radius.card))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.card)
                        .strokeBorder(outline, lineWidth: outlineWidth)
                )
                HStack(spacing: Space.xs) {
                    Text(theme.id)
                        .font(.geist(.label, .medium))
                        .foregroundStyle(Color.label(active: selected || hovered))
                    if selected { Symbol("check").foregroundStyle(Color.link) }
                }.frame(height: 20)
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(Motion.hover, value: hovered)
        .accessibilityLabel(theme.id + " theme")
        .selectedTrait(selected)
    }

    private func line(_ color: Int, _ width: CGFloat) -> some View {
        Capsule()
            .fill(Color(hex: color))
            .frame(width: width, height: 4)
    }

    private func code(_ words: [(color: Int, width: CGFloat)], _ fill: Int) -> some View {
        HStack(spacing: 6) {
            ForEach(words.indices, id: \.self) { line(words[$0].color, words[$0].width) }
        }
        .padding(.horizontal, Space.s)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(hex: fill))
    }
}
