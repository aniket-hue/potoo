import Observation
import SwiftUI

/// A theme's colors, built once. Each one follows light and dark by itself.
struct ThemeColors {
    let canvas, rail, lowest, surface, high, highest: Color
    let border, rowLine, boxLine: Color
    let text, soft, muted, accent, onAccent: Color
    let mint, coral, amber: Color
    let added, removed, addedGutter, removedGutter: Color

    init(_ theme: Theme) {
        func pick(_ value: @escaping (Scheme) -> Int) -> Color {
            let dark = NSColor(hex: value(theme.dark)), light = NSColor(hex: value(theme.light))
            return Color(
                nsColor: NSColor(name: nil) { appearance in
                    if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua { return dark }
                    return light
                }
            )
        }

        canvas = pick(\.base)
        lowest = pick(\.lowest)
        rail = pick { $0.raised(0.03) }
        surface = pick { $0.raised(0.06) }
        high = pick { $0.raised(0.1) }
        highest = pick { $0.raised(0.17) }
        border = pick { $0.raised(0.18) }
        rowLine = pick { $0.raised(0.09) }
        boxLine = pick { $0.raised(0.45) }
        text = pick(\.text)
        soft = pick { $0.quiet(0.12) }
        muted = pick(\.muted)
        accent = pick(\.accent)
        onAccent = pick(\.onAccent)
        mint = pick(\.green)
        coral = pick(\.red)
        amber = pick(\.yellow)
        added = pick { $0.tint($0.addedTint, 0.13) }
        removed = pick { $0.tint($0.red, 0.13) }
        addedGutter = pick { $0.tint($0.addedTint, 0.25) }
        removedGutter = pick { $0.tint($0.red, 0.25) }
    }
}

/// The chosen theme. Views that read a color are tracked, so only they redraw on a change and nothing typed is lost.
final class ThemeStore: Observable {
    static let shared = ThemeStore()
    private let registrar = ObservationRegistrar()
    private var value: Theme
    private var colors: ThemeColors

    private init() {
        value = Theme.named(UserDefaults.standard.string(forKey: "theme") ?? "")
        colors = ThemeColors(value)
    }

    var theme: Theme {
        get {
            registrar.access(self, keyPath: \.theme)
            return value
        }

        set {
            registrar.withMutation(of: self, keyPath: \.theme) {
                value = newValue
                colors = ThemeColors(newValue)
            }

            UserDefaults.standard.set(newValue.id, forKey: "theme")
        }
    }

    var palette: ThemeColors {
        registrar.access(self, keyPath: \.theme)
        return colors
    }
}
