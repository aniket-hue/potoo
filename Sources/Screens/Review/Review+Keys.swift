import SwiftUI

extension Review {
    var panelOpen: Bool { draft != nil || reviewing || palette }

    /// Letters go to a text field, not to the shortcuts. The whole file is a text view too, but nobody types there.
    var typing: Bool {
        let inTextView = NSApp.keyWindow?.firstResponder is NSTextView
        return focus || (inTextView && !showFile)
    }

    func press(_ key: KeyPress) -> KeyPress.Result {
        guard !typing, !panelOpen else { return .ignored }
        if key.characters == "d" && key.modifiers == .command {
            toggleFile()
            return .handled
        }

        if key.modifiers == [.command, .option] {
            if key.key == .downArrow {
                step(1)
                return .handled
            }

            if key.key == .upArrow {
                step(-1)
                return .handled
            }
        }

        guard key.modifiers.isEmpty, store.section == "Files" else { return .ignored }
        if key.characters == "j" {
            step(1)
            return .handled
        }

        if key.characters == "k" {
            step(-1)
            return .handled
        }

        if key.characters == "c", let hover = hover.target, !showFile {
            comment(on: hover)
            return .handled
        }

        if key.characters == "v", let selected = store.selected {
            toggleViewed(selected)
            return .handled
        }

        return .ignored
    }

    /// Runs a command picked in the jump menu. The rest of them are page names.
    func run(_ command: String, _ snapshot: Snapshot) {
        switch command {
        case "Switch diff layout":
            if layout == .split { layout = .unified } else { layout = .split }
        case "Write review":
            if snapshot.state == "open" { startReview(.comment) }
        case "Mark viewed":
            if let selected = store.selected { toggleViewed(selected) }
        default:
            store.section = command
        }
    }

    func toggleViewed(_ path: String) {
        store.toggleViewed(path, foldViewed: foldViewed)
        if advanceViewed, store.viewed.contains(path) { selectUnviewed(after: path) }
    }

    /// The next file still to read, wrapping to the top. Does nothing once all are viewed.
    func selectUnviewed(after path: String) {
        let names = store.shown(matching: filter).map(\.filename)
        guard let index = names.firstIndex(of: path) else { return }
        let ahead = names[(index + 1)...] + names[..<index]
        if let next = ahead.first(where: { !store.viewed.contains($0) }) { select(next) }
    }

    func select(_ path: String) {
        // The file or thread asked for may not be among the new changes.
        if store.since, !store.shown.contains(where: { $0.filename == path }) { store.since = false }
        entry = nil
        showFile = false
        store.section = "Files"
        store.selected = path
        focus = false
        hover.target = nil
    }

    func step(_ delta: Int) {
        let list = store.shown(matching: filter)
        guard !list.isEmpty else { return }
        // Without a selected file, J starts at the top and K at the bottom.
        var next = 0
        if let current = list.firstIndex(where: { $0.filename == store.selected }) {
            next = (current + delta + list.count) % list.count
        } else if delta < 0 {
            next = list.count - 1
        }

        select(list[next].filename)
    }

    func toggleFile() {
        guard let selected = store.selected, let change = store.changes.first(where: { $0.filename == selected }),
            change.status != "removed", change.sha != nil
        else { return }
        store.section = "Files"
        showFile.toggle()
        hover.target = nil
    }
}
