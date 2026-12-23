import SwiftUI

struct StudioButton: ButtonStyle {
    var primary = false
    var small = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration, primary: primary, small: small, enabled: enabled)
    }

    private struct Face: View {
        let configuration: Configuration
        let primary: Bool
        let small: Bool
        let enabled: Bool
        @ViewState private var hovered = false

        private var accented: Bool { primary && enabled }

        private var fill: Color {
            if accented { return .studioAccent }
            if hovered && enabled { return .highest }
            return .high
        }

        private var stroke: Color {
            if accented { return .clear }
            return .border
        }

        private var textColor: Color {
            if accented { return .onAccent }
            return .text
        }

        private var weight: Font.Weight {
            if primary { return .semibold }
            return .medium
        }

        private var height: CGFloat {
            if small { return Size.small }
            return Size.control
        }

        private var sidePadding: CGFloat {
            if small { return Space.s }
            return Space.m
        }

        private var brightness: Double {
            if accented && hovered { return 0.06 }
            return 0
        }

        private var scale: CGFloat {
            if configuration.isPressed { return 0.97 }
            return 1
        }

        private var opacity: Double {
            if !enabled { return 0.4 }
            if configuration.isPressed { return 0.7 }
            return 1
        }

        var body: some View {
            configuration.label.font(.geist(.label, weight)).lineLimit(1)
                .foregroundStyle(textColor)
                .padding(.horizontal, sidePadding)
                .frame(height: height)
                .control(fill: fill, stroke: stroke)
                .brightness(brightness)
                .opacity(opacity)
                .scaleEffect(scale)
                .contentShape(Rectangle())
                .animation(Motion.hover, value: hovered)
                .animation(Motion.hover, value: configuration.isPressed)
                .onHover { hovered = $0 }
        }
    }
}

/// The face of an icon button, separate so SettingsLink can wear it too.
struct IconFace: View {
    let symbol: String
    var small = false
    var active = false
    @ViewState private var hovered = false

    private var tint: Color {
        if active { return .link }
        if hovered { return .text }
        return .muted
    }

    private var fill: Color {
        if hovered || active { return .highest }
        return .clear
    }

    private var side: CGFloat {
        if small { return Size.small }
        return Size.control
    }

    var body: some View {
        Symbol(symbol).foregroundStyle(tint)
            .frame(width: side, height: side)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.control))
            .animation(Motion.hover, value: hovered)
            .contentShape(Rectangle())
            .onHover { hovered = $0 }
    }
}

struct IconButton: View {
    let symbol: String
    let help: String
    var small = false
    var active = false
    let action: () -> Void

    var body: some View {
        Button(action: action) { IconFace(symbol: symbol, small: small, active: active) }
            .buttonStyle(.plain)
            .help(help)
            .accessibilityLabel(help)
    }
}
