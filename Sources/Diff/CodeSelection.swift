import SwiftUI

/// Text selected with the mouse in a diff. It is ours because every diff line is its own view, and SwiftUI can't select across views.
final class CodeSelection: ObservableObject {
    /// Unified reads every row; split reads one side.
    enum Column {
        case both, old, new

        init(_ layout: DiffLayout, side: String) {
            if layout == .unified {
                self = .both
            } else if side == "LEFT" {
                self = .old
            } else {
                self = .new
            }
        }
    }

    private struct Spot {
        let row: Int
        let range: NSRange
    }

    @Published private var anchor: Spot?
    @Published private var head: Spot?
    private var path = ""
    private var column = Column.both
    private var lines: [PatchLine] = []
    private var clicks = 1
    private var dragging = false
    private weak var page: NSView?
    private var monitor: Any?

    // MARK: Mouse

    /// The row and character under the pointer. `clicks` 2 takes a word, 3 a line.
    func drag(_ row: PatchLine, at offset: Int, path: String, column: Column, lines: [PatchLine]) {
        let event = NSApp.currentEvent
        let starts = !dragging
        if starts {
            dragging = true
            clicks = event?.clickCount ?? 1
            page =
                event.flatMap { $0.window?.contentView?.hitTest($0.locationInWindow) }?.enclosingScrollView?
                .documentView
            // A reply box that still has the keyboard would take ⌘C.
            if let window = event?.window, window.firstResponder is NSTextView { window.makeFirstResponder(nil) }
        }

        let spot = Spot(row: row.id, range: unit(in: row.code, at: offset))
        let extends =
            event?.modifierFlags.contains(.shift) == true && anchor != nil && self.path == path && self.column == column
        if starts && !extends {
            self.path = path
            self.column = column
            self.lines = lines
            anchor = spot
        }

        head = spot
        if !starts, let event, event.type == .leftMouseDragged { page?.autoscroll(with: event) }
    }

    func drop() { dragging = false }

    private func unit(in code: String, at offset: Int) -> NSRange {
        let length = code.utf16.count
        if clicks >= 3 { return NSRange(location: 0, length: length) }
        if clicks == 2 && length > 0 {
            return NSAttributedString(string: code).doubleClick(at: min(offset, length - 1))
        }

        return NSRange(location: offset, length: 0)
    }

    // MARK: Reading

    private var ends: (first: Spot, last: Spot)? {
        guard let anchor, let head else { return nil }
        if anchor.row <= head.row { return (anchor, head) }
        return (head, anchor)
    }

    /// The selected part of a row, and whether the selection goes on to the next one.
    func part(of row: PatchLine, path: String, column: Column) -> (range: NSRange, continues: Bool)? {
        guard self.path == path, self.column == column else { return nil }
        return part(of: row)
    }

    private func part(of row: PatchLine) -> (range: NSRange, continues: Bool)? {
        guard let (first, last) = ends, (first.row...last.row).contains(row.id) else { return nil }
        let code = row.code as NSString
        var start = 0
        var end = code.length
        if first.row == last.row {
            start = min(first.range.location, last.range.location)
            end = max(NSMaxRange(first.range), NSMaxRange(last.range))
        } else if row.id == first.row {
            start = first.range.location
        } else if row.id == last.row {
            end = NSMaxRange(last.range)
        }

        let continues = row.id < last.row
        if start == end && !continues { return nil }
        var range = NSRange(location: start, length: end - start)
        // Never cut an emoji in half.
        if range.length > 0 { range = code.rangeOfComposedCharacterSequences(for: range) }
        return (range, continues)
    }

    var text: String {
        guard let (first, last) = ends else { return "" }
        var parts: [String] = []
        for row in lines where (first.row...last.row).contains(row.id) && row.belongs(to: column) {
            let range = part(of: row)?.range ?? NSRange(location: 0, length: 0)
            parts.append((row.code as NSString).substring(with: range).replacingOccurrences(of: "\r", with: ""))
        }

        return parts.joined(separator: "\n")
    }

    func copy() {
        let text = text
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    // MARK: Keyboard and clicks elsewhere

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { [weak self] event in
            guard let self, self.take(event) else { return event }
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        clear()
    }

    private func clear() {
        dragging = false
        guard anchor != nil else { return }
        anchor = nil
        head = nil
    }

    private func take(_ event: NSEvent) -> Bool {
        if event.type == .leftMouseDown {
            // Like a web page: a click anywhere drops the selection, except on a scroll bar or with Shift.
            let hit = event.window?.contentView?.hitTest(event.locationInWindow)
            if !(hit is NSScroller) && !event.modifierFlags.contains(.shift) { clear() }
            dragging = false
            return false
        }

        let keys = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard keys == .command, event.charactersIgnoringModifiers == "c", !text.isEmpty,
            !(event.window?.firstResponder is NSTextView)
        else { return false }
        copy()
        return true
    }
}
