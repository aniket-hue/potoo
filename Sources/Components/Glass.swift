import SwiftUI

/// Frosted panel for things that float over a screen. Never put it behind code: the tint keeps text at full contrast.
struct Glass<S: InsettableShape>: ViewModifier {
    let shape: S
    var tint = Color.popover
    @Environment(\.accessibilityReduceTransparency) private var solid

    private var tintOpacity: Double {
        if solid { return 1 }
        return 0.82
    }

    func body(content: Content) -> some View {
        content.background {
            if !solid { shape.fill(.ultraThinMaterial) }
            shape.fill(tint).opacity(tintOpacity)
        }
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.popLine, lineWidth: 1) }
        .shadow(color: .black.opacity(0.28), radius: 20, y: 8)
    }
}
