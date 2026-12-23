import SwiftUI

struct CodeStyle: Hashable {
    let family: String
    let size: Int
    let dark: Bool
    let theme: String
    /// Line height as a multiple of the font size.
    let spacing: Double
    var key: String { "\(family):\(size):\(dark):\(theme):\(spacing)" }

    var scheme: Scheme {
        if dark { return Theme.named(theme).dark }
        return Theme.named(theme).light
    }

    /// Whole points, so the colored lines of a diff never meet on half a pixel.
    var rowHeight: CGFloat { (CGFloat(size) * spacing).rounded() }

    var font: NSFont {
        if family != "System Mono", let font = NSFont(name: family, size: CGFloat(size)) { return font }
        return NSFont.monospacedSystemFont(ofSize: CGFloat(size), weight: .regular)
    }
}

struct CodePreferences: DynamicProperty {
    @AppStorage("codeFont") var family = "DMMono-Regular"
    @AppStorage("lineNumbers") var lineNumbers = true
    @AppStorage("wrapLines") var wrap = false
    @AppStorage("fontSize") var size = 14
    @AppStorage("lineHeight") var spacing = 1.6
    @Environment(\.colorScheme) private var scheme

    var style: CodeStyle {
        CodeStyle(
            family: family,
            size: size,
            dark: scheme == .dark,
            theme: ThemeStore.shared.theme.id,
            spacing: spacing
        )
    }
}

enum Syntax {
    // Lightweight token colours shared by the file viewer and unified diff.
    private static let tokens = try! NSRegularExpression(
        pattern: ##"""
            (//[^\r\n]*|/\*[\s\S]*?\*/|^\s*#[ \t][^\r\n]*)|("(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|\x60(?:\\.|[^\x60\\])*\x60)|\b(import|export|default|from|as|if|else|guard|switch|case|break|continue|for|while|in|of|return|throw|throws|try|catch|do|finally|new|class|interface|struct|enum|type|protocol|extends|implements|extension|public|private|internal|static|final|let|var|const|function|func|fn|def|async|await|yield|this|self|super|true|false|null|nil|undefined|void|package|go|defer|val|mut|pub|use|match|where|is|not|and|or|lambda|with|pass|raise|except|None|True|False)\b|\b(0x[0-9a-fA-F]+|\d+(?:\.\d+)?)\b|\b([A-Z][\w]*)\b|\b([a-z_]\w*)(?=\s*\()
            """##,
        options: [.anchorsMatchLines]
    )

    /// Comment, string, keyword, number, type, function: the order of the groups in `tokens`.
    private static func palette(_ scheme: Scheme) -> [NSColor] {
        [scheme.comment, scheme.green, scheme.purple, scheme.orange, scheme.cyan, scheme.accent].map {
            NSColor(hex: $0)
        }
    }

    /// One diff line. The start of a block comment may be outside the patch, so ` * text` counts as a comment.
    static func line(_ code: String, style: CodeStyle) -> NSAttributedString {
        let text = code.trimmingCharacters(in: .whitespaces)
        let opens = text.hasPrefix("/*") && !text.contains("*/")
        let continues = text == "*" || text.hasPrefix("* ") || text.hasPrefix("*/")
        guard opens || continues else { return paint(code, style: style) }
        let palette = Self.palette(style.scheme)
        return NSAttributedString(string: code, attributes: [.font: style.font, .foregroundColor: palette[0]])
    }

    static func paint(_ code: String, style: CodeStyle) -> NSAttributedString {
        let palette = Self.palette(style.scheme)
        let result = NSMutableAttributedString(
            string: code,
            attributes: [
                .font: style.font,
                .foregroundColor: NSColor(hex: style.scheme.text),
            ]
        )
        result.beginEditing()
        tokens.enumerateMatches(in: code, range: NSRange(location: 0, length: result.length)) { match, _, stop in
            if Task.isCancelled {
                stop.pointee = true
                return
            }

            guard let match else { return }
            for index in palette.indices where match.range(at: index + 1).location != NSNotFound {
                var color = palette[index]
                let end = NSMaxRange(match.range)
                // A string right before a colon (58) is a key, as in JSON.
                if index == 1, end < result.length, result.mutableString.character(at: end) == 58 {
                    color = palette[4]
                }

                result.addAttribute(.foregroundColor, value: color, range: match.range)
                break
            }
        }

        result.endEditing()
        return result
    }
}
