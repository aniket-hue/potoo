import SwiftUI

extension NSColor {
    convenience init(hex: Int, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat(hex >> 16 & 255) / 255,
            green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255,
            alpha: alpha
        )
    }
}

extension Color {
    init(hex: Int) { self.init(nsColor: NSColor(hex: hex)) }

    private static var now: ThemeColors { ThemeStore.shared.palette }
    static var canvas: Color { now.canvas }
    static var rail: Color { now.rail }
    static var lowest: Color { now.lowest }
    static var surface: Color { now.surface }
    static var control: Color { now.surface }
    static var high: Color { now.high }
    static var highest: Color { now.highest }
    static var border: Color { now.border }
    static var rowLine: Color { now.rowLine }
    static var boxLine: Color { now.boxLine }
    static var text: Color { now.text }
    static var soft: Color { now.soft }
    static var muted: Color { now.muted }
    static var studioAccent: Color { now.accent }
    static var onAccent: Color { now.onAccent }
    static var link: Color { now.accent }
    static var mint: Color { now.mint }
    static var coral: Color { now.coral }
    static var amber: Color { now.amber }
    static var added: Color { now.added }
    static var removed: Color { now.removed }
    static var addedGutter: Color { now.addedGutter }
    static var removedGutter: Color { now.removedGutter }
    static var plusText: Color { now.mint }
    static var minusText: Color { now.coral }
    static var popover: Color { now.surface }
    static var popLine: Color { now.border }
    static var rowHover: Color { now.rail }
}

extension Color {
    /// Text of a tab or a choice: bright when it is the active one.
    static func label(active: Bool) -> Color {
        if active { return .text }
        return .muted
    }
}
