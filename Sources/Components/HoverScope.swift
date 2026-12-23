import SwiftUI

private struct PointerInside: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var pointerInside: Bool {
        get { self[PointerInside.self] }
        set { self[PointerInside.self] = newValue }
    }
}

private struct HoverScope: ViewModifier {
    @ViewState private var inside = false

    func body(content: Content) -> some View {
        content.environment(\.pointerInside, inside)
            .contentShape(Rectangle())
            .onHover { inside = $0 }
            .animation(Motion.hover, value: inside)
    }
}

private struct ShownOnHover: ViewModifier {
    let always: Bool
    @Environment(\.pointerInside) private var inside

    private var opacity: Double {
        if inside || always { return 1 }
        return 0
    }

    func body(content: Content) -> some View { content.opacity(opacity) }
}

extension View {
    /// Marks the area whose `shownOnHover` parts appear with the pointer.
    func hoverScope() -> some View { modifier(HoverScope()) }
    func shownOnHover(always: Bool) -> some View { modifier(ShownOnHover(always: always)) }
}
