import SwiftUI

/// Switches between PRs and Viewer. Floats over the bottom left corner and shows names under the pointer.
struct ModeDock: View {
    @Binding var viewer: Bool
    @ViewState private var open = false
    @Namespace private var track

    var body: some View {
        HStack(spacing: 2) {
            item("PRs", symbol: "pull-request", value: false)
            item("Viewer", symbol: "folder", value: true)
        }
        .padding(Space.xs)
        .frame(height: Size.dock)
        .modifier(Glass(shape: Capsule(), tint: .high))
        .contentShape(Capsule())
        .onHover { open = $0 }
        .animation(Motion.quick, value: viewer)
        .animation(Motion.quick, value: open)
    }

    private var itemPadding: CGFloat {
        if open { return Space.m }
        return Space.s
    }

    private func iconColor(on: Bool) -> Color {
        if on { return .studioAccent }
        return .muted
    }

    private func item(_ label: String, symbol: String, value: Bool) -> some View {
        let on = viewer == value
        return Button {
            viewer = value
        } label: {
            HStack(spacing: 6) {
                Symbol(symbol).foregroundStyle(iconColor(on: on))
                if open {
                    Text(label)
                        .font(.geist(.label, .medium))
                        .foregroundStyle(Color.label(active: on))
                        .fixedSize()
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, itemPadding)
            .frame(maxHeight: .infinity)
            .background {
                if on { Capsule().fill(Color.studioAccent.opacity(0.16)).matchedGeometryEffect(id: "thumb", in: track) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(label + "  ⌘B")
        .accessibilityLabel(label)
        .selectedTrait(on)
    }
}
