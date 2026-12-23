import SwiftUI

/// Viewer's icon strip. Each icon opens its panel; a click on the open one hides the sidebar.
struct ActivityBar: View {
    @Binding var changes: Bool
    @Binding var hidden: Bool
    /// A folder without git has no changes to show.
    let plainFolder: Bool
    @Namespace private var track

    private enum Panel { case files, changes }

    private var current: Panel {
        if changes && !plainFolder { return .changes }
        return .files
    }

    private var changesLabel: String {
        if plainFolder { return "Changes, only for Git repositories" }
        return "Changes"
    }

    var body: some View {
        VStack(spacing: 0) {
            item(.files, "Files", symbol: "description")
            item(.changes, changesLabel, symbol: "branch").disabled(plainFolder)
            Spacer(minLength: 0)
        }
        .padding(.top, Space.xs)
        .frame(width: Size.rail)
        .frame(maxHeight: .infinity)
        .background(Color.canvas)
        .edge(.trailing)
        .animation(Motion.quick, value: current)
    }

    private func item(_ panel: Panel, _ label: String, symbol: String) -> some View {
        ActivityIcon(label: label, symbol: symbol, active: panel == current, track: track) { choose(panel) }
    }

    private func choose(_ panel: Panel) {
        if panel == current {
            hidden.toggle()
            return
        }

        hidden = false
        changes = panel == .changes
    }
}

private struct ActivityIcon: View {
    let label: String
    let symbol: String
    let active: Bool
    let track: Namespace.ID
    let action: () -> Void
    @ViewState private var hovered = false
    @Environment(\.isEnabled) private var enabled

    private var tint: Color {
        if active { return .studioAccent }
        if hovered && enabled { return .text }
        return .muted
    }

    private var opacity: Double {
        if enabled { return 1 }
        return 0.4
    }

    var body: some View {
        Button(action: action) {
            Symbol(symbol, 24)
                .foregroundStyle(tint)
                .opacity(opacity)
                .frame(width: Size.rail, height: Size.rail)
                .background {
                    if active {
                        RoundedRectangle(cornerRadius: Radius.control)
                            .fill(Color.studioAccent.opacity(0.16))
                            .padding(Space.xs)
                            .matchedGeometryEffect(id: "thumb", in: track)
                    }
                }
                .contentShape(Rectangle())
                .animation(Motion.hover, value: hovered)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(label)
        .accessibilityLabel(label)
        .selectedTrait(active)
    }
}
