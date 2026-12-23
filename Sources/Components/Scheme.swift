import SwiftUI

/// The few colors a theme picks. Every other color is blended from them, so all themes share the same contrast steps.
struct Scheme {
    let base, text, accent, onAccent: Int
    let green, red, yellow, cyan, purple, orange: Int
    let dark: Bool

    // Code sits on the deepest dark surface, or on the cleanest light one.
    var lowest: Int {
        if dark { return Self.mix(base, 0x000000, 0.28) }
        return Self.mix(base, 0xFFFFFF, 0.75)
    }

    // Raised surfaces lean toward the accent, which keeps each theme's own tone.
    func raised(_ amount: Double) -> Int { Self.mix(base, Self.mix(text, accent, 0.35), amount) }
    func quiet(_ amount: Double) -> Int { Self.mix(text, base, amount) }

    // Light backgrounds wash out grey text sooner, so it fades less there.
    var muted: Int {
        if dark { return quiet(0.3) }
        return quiet(0.18)
    }

    var comment: Int {
        if dark { return quiet(0.38) }
        return quiet(0.18)
    }

    func tint(_ color: Int, _ amount: Double) -> Int { Self.mix(lowest, color, amount) }

    // A little cyan keeps yellow-greens from turning muddy behind code.
    var addedTint: Int { Self.mix(green, cyan, 0.3) }

    static func mix(_ a: Int, _ b: Int, _ amount: Double) -> Int {
        var result = 0
        for shift in [16, 8, 0] {
            let from = Double(a >> shift & 255), to = Double(b >> shift & 255)
            result |= Int((from + (to - from) * amount).rounded()) << shift
        }

        return result
    }
}
