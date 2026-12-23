import SwiftUI

/// The log as one text view, so a selection can cross lines.
struct LogText: NSViewRepresentable {
    let lines: [LogLine]
    /// The line to bring to the middle.
    let focus: Int?
    let theme: String
    /// Read so a change in Settings updates an open log.
    let bars: Bool

    final class State {
        var theme: String?
        var focus: Int?
        var places: [Int: NSRange] = [:]
    }

    func makeCoordinator() -> State { State() }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let text = scroll.documentView as! NSTextView
        scroll.drawsBackground = false
        text.drawsBackground = false
        text.isEditable = false
        text.textContainerInset = NSSize(width: 0, height: Space.s)
        text.textContainer?.lineFragmentPadding = Space.l
        return scroll
    }

    func updateNSView(_ view: NSScrollView, context: Context) {
        guard let text = view.documentView as? NSTextView else { return }
        view.useThinScrollers()
        let state = context.coordinator
        if state.theme != theme {
            state.theme = theme
            text.selectedTextAttributes = [.backgroundColor: NSColor(Color.studioAccent.opacity(0.38))]
            text.textStorage?.setAttributedString(styled(&state.places))
        }

        guard state.focus != focus, let focus, let range = state.places[focus] else { return }
        state.focus = focus
        // The view has no size yet on its first pass.
        DispatchQueue.main.async { center(range, in: text, view) }
    }

    private func center(_ range: NSRange, in text: NSTextView, _ view: NSScrollView) {
        guard let layout = text.layoutManager, let container = text.textContainer else { return }
        layout.ensureLayout(for: container)
        let box = layout.boundingRect(
            forGlyphRange: layout.glyphRange(forCharacterRange: range, actualCharacterRange: nil),
            in: container
        )
        let furthest = max(0, text.frame.height - view.contentSize.height)
        let top = min(max(0, box.midY + text.textContainerOrigin.y - view.contentSize.height / 2), furthest)
        text.scroll(NSPoint(x: 0, y: top))
    }

    private func styled(_ places: inout [Int: NSRange]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let font = NSFont(name: "DMMono-Regular", size: 13) ?? .monospacedSystemFont(ofSize: 13, weight: .regular)
        let spacing = NSMutableParagraphStyle()
        spacing.paragraphSpacing = 4
        for line in lines {
            var attributes: [NSAttributedString.Key: Any] = [
                .font: font, .foregroundColor: NSColor(line.color), .paragraphStyle: spacing,
            ]
            if line.kind == .error { attributes[.backgroundColor] = NSColor(Color.coral.opacity(0.16)) }
            let start = result.length
            result.append(NSAttributedString(string: line.text, attributes: attributes))
            places[line.id] = NSRange(location: start, length: result.length - start)
            attributes[.backgroundColor] = nil
            result.append(NSAttributedString(string: "\n", attributes: attributes))
        }

        return result
    }
}
