import SwiftUI

struct JumpMenu: View {
    let changes: [Change]
    let pulls: [Pull]
    let select: (String) -> Void
    let open: (Pull) -> Void
    let search: (String) -> Void
    let run: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @ViewState private var text = ""

    private func matches(_ value: String) -> Bool {
        text.isEmpty || value.localizedCaseInsensitiveContains(text)
    }

    private func item(_ id: String, _ symbol: String, _ title: String, _ detail: String = "", run: @escaping () -> Void)
        -> PaletteItem
    {
        PaletteItem(id: id, symbol: symbol, title: title, detail: detail) {
            dismiss()
            run()
        }
    }

    private var commands: [PaletteItem] {
        let all = [
            (title: "Conversation", symbol: "chat-bubble"), (title: "Checks", symbol: "verified"),
            (title: "Commits", symbol: "commit"),
            (title: "Description", symbol: "description"), (title: "Switch diff layout", symbol: "view-sidebar"),
            (title: "Mark viewed", symbol: "check"), (title: "Write review", symbol: "rate-review"),
        ]
        return all.filter { matches($0.title) }.map { command in
            item("command:" + command.title, command.symbol, command.title) { run(command.title) }
        }
    }

    private var files: [PaletteItem] {
        changes.filter { matches($0.filename) }.prefix(15).map { change in
            let path = change.filename as NSString
            return item("file:" + change.filename, "code", path.lastPathComponent, path.deletingLastPathComponent) {
                select(change.filename)
            }
        }
    }

    private var otherPulls: [PaletteItem] {
        pulls.filter { matches($0.id + " " + $0.title) }.prefix(12).map { pr in
            item("pull:" + pr.id, "pull-request", pr.title, pr.id) { open(pr) }
        }
    }

    // Typed text looks for files first, so Return opens the best file match.
    private var items: [PaletteItem] {
        if text.isEmpty { return commands + files + otherPulls }
        let searchGitHub = item("search", "search", "Search GitHub for “\(text)”") { search(text) }
        return files + commands + otherPulls + [searchGitHub]
    }

    var body: some View {
        Palette(prompt: "Jump to file, PR or command", text: $text, items: items, close: { dismiss() }) { EmptyView() }
    }
}
