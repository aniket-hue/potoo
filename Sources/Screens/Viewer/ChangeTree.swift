import SwiftUI

/// The changed files as folders, drawn as a flat list of rows so the sidebar stays lazy.
struct ChangeTree {
    struct Row: Identifiable {
        /// The full path. Folders end in "/", so a folder and a file never share an id.
        let id: String
        let title: String
        let depth: Int
        /// Nil for a folder.
        let change: Change?
        /// Every file below a folder.
        var files: [String] = []
    }

    private final class Folder {
        var folders: [String: Folder] = [:]
        var files: [(name: String, change: Change)] = []
    }

    let rows: [Row]
    /// Files in the order the rows show them, so J and K move the way the eye does.
    var changes: [Change] { rows.compactMap(\.change) }

    init(_ changes: [Change]) {
        let root = Folder()
        for change in changes {
            var parts = change.filename.split(separator: "/").map(String.init)
            let name = parts.popLast() ?? change.filename
            var folder = root
            for part in parts {
                let next = folder.folders[part] ?? Folder()
                folder.folders[part] = next
                folder = next
            }

            folder.files.append((name, change))
        }

        rows = Self.list(root, path: "", depth: 0)
    }

    /// Rows left after folding, where a folded folder hides everything below it.
    func visible(folded: Set<String>) -> [Row] {
        if folded.isEmpty { return rows }
        var visible: [Row] = []
        var closedFolder: String?
        for row in rows {
            if let closedFolder, row.id.hasPrefix(closedFolder) { continue }
            closedFolder = nil
            if folded.contains(row.id) { closedFolder = row.id }
            visible.append(row)
        }

        return visible
    }

    /// Folders before files, each by name, like the repository browser.
    private static func list(_ folder: Folder, path: String, depth: Int) -> [Row] {
        var rows: [Row] = []
        for (name, subfolder) in folder.folders.sorted(by: { before($0.key, $1.key) }) {
            var child = subfolder
            var title = name
            // A folder that only holds one folder joins it on one row: src/models/canvas.
            while child.files.isEmpty, child.folders.count == 1, let only = child.folders.first {
                title += "/" + only.key
                child = only.value
            }

            let id = path + title + "/"
            let inside = list(child, path: id, depth: depth + 1)
            rows.append(
                Row(id: id, title: title, depth: depth, change: nil, files: inside.compactMap { $0.change?.filename })
            )
            rows += inside
        }

        for file in folder.files.sorted(by: { before($0.name, $1.name) }) {
            rows.append(Row(id: file.change.filename, title: file.name, depth: depth, change: file.change))
        }

        return rows
    }

    private static func before(_ a: String, _ b: String) -> Bool { a.localizedStandardCompare(b) == .orderedAscending }
}

/// The change tree in a sidebar, for a PR or for local edits.
struct ChangeList: View {
    let tree: ChangeTree
    let searching: Bool
    @Binding var folded: Set<String>
    let selected: String?
    var highlighted = true
    var viewed = Set<String>()
    let select: (String) -> Void

    private var rows: [ChangeTree.Row] {
        // A search shows its matches even inside closed folders.
        if searching { return tree.rows }
        return tree.visible(folded: folded)
    }

    var body: some View {
        let rows = rows
        ScrollViewReader { proxy in
            ThinScroll {
                LazyVStack(alignment: .leading, spacing: 1) {
                    if rows.isEmpty && searching { Notice("No matching files") }
                    ForEach(rows) { row in
                        if let change = row.change { fileRow(row, change) } else { folderRow(row) }
                    }
                }
                .padding(.horizontal, Space.s)
                .padding(.bottom, Space.s)
            }.onChange(of: selected) {
                guard let selected else { return }
                // J and K can walk into a closed folder, so open the way to the file.
                let closed = folded.filter { selected.hasPrefix($0) }
                if !closed.isEmpty { folded.subtract(closed) }
                proxy.scrollTo(selected)
            }
        }
    }

    private func fileRow(_ row: ChangeTree.Row, _ change: Change) -> some View {
        ListRow(
            title: row.title,
            symbol: fileSymbol(row.id),
            indent: indent(row),
            selected: selected == row.id && highlighted
        ) {
            select(row.id)
        } trailing: {
            if viewed.contains(row.id) { Symbol("check").foregroundStyle(Color.mint) }
            DiffStat(added: change.additions, removed: change.deletions, quiet: true)
        }.help("\(change.status) · \(row.id)")
    }

    private func folderRow(_ row: ChangeTree.Row) -> some View {
        let open = searching || !folded.contains(row.id)
        return ListRow(title: row.title, symbol: folderSymbol(open: open), indent: indent(row)) {
            withAnimation(Motion.quick) {
                if open { folded.insert(row.id) } else { folded.remove(row.id) }
            }
        } trailing: {
            // A closed folder still says when everything inside is read.
            if !open {
                if viewed.isSuperset(of: row.files) { Symbol("check").foregroundStyle(Color.mint) }
                Text("\(row.files.count)")
            }

            Disclosure(open: open)
        }
        .disabled(searching)
        .help(row.id)
        .accessibilityValue(openLabel(open))
    }

    private func openLabel(_ open: Bool) -> String {
        if open { return "Open" }
        return "Closed"
    }

    private func indent(_ row: ChangeTree.Row) -> CGFloat { CGFloat(min(row.depth, 8)) * Space.m }
}
