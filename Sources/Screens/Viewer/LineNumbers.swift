import SwiftUI

// Only draw visible line starts. Wrapped continuations share their source line number.
final class LineNumbers: NSRulerView {
    weak var content: NSAttributedString?
    private var lines = [Int: Int]()
    private var fontSize = 14

    func configure(_ value: NSAttributedString, size: Int) {
        content = value
        fontSize = size
        lines = [0: 1]
        for (offset, unit) in value.string.utf16.enumerated() where unit == 10 {
            lines[offset + 1] = lines.count + 1
        }

        ruleThickness = max(36, 16 + CGFloat(String(lines.count).count * size) * 0.65)
    }

    // The stock ruler paints its own grey strip and a divider that spills over the header.
    override func draw(_ dirtyRect: NSRect) {
        drawHashMarksAndLabels(in: dirtyRect)
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let text = clientView as? NSTextView, let layout = text.layoutManager,
            let container = text.textContainer
        else { return }
        let origin = text.textContainerOrigin
        let visible = text.visibleRect.offsetBy(dx: -origin.x, dy: -origin.y)
        let range = layout.glyphRange(forBoundingRect: visible, in: container)
        let font =
            NSFont(name: "DMMono-Regular", size: CGFloat(fontSize))
            ?? NSFont.monospacedSystemFont(ofSize: CGFloat(fontSize), weight: .regular)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor(Color.muted)]
        layout.enumerateLineFragments(forGlyphRange: range) { line, _, _, glyphs, _ in
            let offset = layout.characterIndexForGlyph(at: glyphs.location)
            guard let number = self.lines[offset] else { return }
            // Sit on the code's own baseline, whatever the line spacing is.
            var baseline = layout.location(forGlyphAt: glyphs.location).y
            // On a line that is only a newline, AppKit counts the paragraph gap in the baseline.
            if glyphs.length == 1, let storage = text.textStorage,
                (storage.string as NSString).character(at: offset) == 10
            {
                baseline -=
                    (storage.attribute(.paragraphStyle, at: offset, effectiveRange: nil) as? NSParagraphStyle)?
                    .paragraphSpacing ?? 0
            }

            let point = self.convert(NSPoint(x: 0, y: origin.y + line.minY + baseline - font.ascender), from: text)
            ("\(number)" as NSString).draw(at: NSPoint(x: 16, y: point.y), withAttributes: attributes)
        }
    }
}
