import AppKit

/// Where each character of one diff line sits, wrapped the way the line is on screen.
struct CodeLayout {
    private let storage: NSTextStorage
    private let manager = NSLayoutManager()
    private let container: NSTextContainer
    /// The text is centered in its row.
    private let top: CGFloat
    private let height: CGFloat

    init(_ code: String, font: NSFont, wrap: Bool, size: CGSize) {
        storage = NSTextStorage(string: code, attributes: [.font: font])
        var width = CGFloat.greatestFiniteMagnitude
        if wrap { width = size.width }
        container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        height = size.height
        top = max(0, (size.height - manager.usedRect(for: container).height) / 2)
    }

    /// The gap between characters nearest to a point.
    func offset(at point: CGPoint) -> Int {
        guard storage.length > 0 else { return 0 }
        let used = manager.usedRect(for: container)
        let inside = CGPoint(x: max(0, point.x), y: min(max(0, point.y - top), used.height - 1))
        var fraction: CGFloat = 0
        var index = manager.characterIndex(
            for: inside,
            in: container,
            fractionOfDistanceBetweenInsertionPoints: &fraction
        )
        if fraction > 0.5 { index += 1 }
        return min(storage.length, index)
    }

    /// Boxes behind the selected characters. They fill the row, so selected lines touch.
    func boxes(_ range: NSRange, continues: Bool, lineBreak: CGFloat) -> [CGRect] {
        var boxes: [CGRect] = []
        if range.length > 0 {
            let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            manager.enumerateEnclosingRects(
                forGlyphRange: glyphs,
                withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
                in: container
            ) { box, _ in
                boxes.append(box.offsetBy(dx: 0, dy: top))
            }
        } else {
            var end: CGFloat = 0
            if storage.length > 0 { end = manager.usedRect(for: container).maxX }
            boxes = [CGRect(x: end, y: top, width: 0, height: 0)]
        }

        guard !boxes.isEmpty else { return [] }
        if continues { boxes[boxes.count - 1].size.width += lineBreak }
        if manager.usedRect(for: container).height < height && boxes.count == 1 && isSingleLine {
            boxes[0].origin.y = 0
            boxes[0].size.height = height
        }

        return boxes
    }

    private var isSingleLine: Bool {
        guard storage.length > 0 else { return true }
        var first = NSRange()
        manager.lineFragmentRect(forGlyphAt: 0, effectiveRange: &first)
        return NSMaxRange(first) == manager.numberOfGlyphs
    }
}
