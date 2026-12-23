import SwiftUI

/// Uncommitted edits in a local folder, read like a PR but without comments.
struct LocalChanges: View {
    let changes: [Change]?
    let error: String?
    @Binding var selected: String?
    let open: (String) -> Void
    @AppStorage("diffLayout") private var layout = DiffLayout.saved
    @AppStorage("foldGenerated") private var foldGenerated = true
    @Environment(\.isEnabled) private var active
    /// Files opened or folded by hand. Generated ones start folded.
    @ViewState private var toggled = Set<String>()
    @ViewState private var highlights = LineCache()
    @ViewState private var hover = LineHover()
    @ViewState private var side = SideScroll()
    @ViewState private var selecting = CodeSelection()

    var body: some View {
        let shown = changes ?? []
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                Text("Uncommitted changes")
                    .font(.geist(.body, .semibold))
                    .foregroundStyle(Color.text)
                DiffStat(added: shown.map(\.additions).reduce(0, +), removed: shown.map(\.deletions).reduce(0, +))
                Spacer()
                Segmented(options: DiffLayout.options, selection: $layout)
            }.toolbarChrome()
            if let error { Notice(error, .coral).padding(.horizontal, Space.s).edge(.bottom) }
            if changes == nil && error == nil {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if shown.isEmpty && error == nil {
                EmptyState(
                    symbol: "check",
                    title: "No uncommitted changes",
                    detail: "Edits show up here as soon as a file is saved."
                )
            } else {
                ThinScroll {
                    LazyVStack(alignment: .leading, spacing: Space.m) {
                        ForEach(shown, id: \.filename) { change in
                            VStack(spacing: 0) {
                                header(change)
                                if isOpen(change) {
                                    Diff(
                                        change: change,
                                        layout: layout,
                                        pr: nil,
                                        sha: "",
                                        cache: highlights,
                                        notes: .constant(CommentIndex()),
                                        threads: .constant([:]),
                                        drafts: .constant([:]),
                                        pending: [],
                                        edit: { _ in },
                                        remove: { _ in },
                                        hover: hover,
                                        scroll: side,
                                        selecting: selecting,
                                        empty:
                                            "No text to show: the file is empty, binary, over 2 MB, or only its name or permissions changed.",
                                        comment: nil
                                    )
                                    .transition(.opacity)
                                }
                            }
                            .card()
                            .id(change.filename)
                        }
                    }.scrollTargetLayout().padding(Space.m)
                }.scrollPosition(id: $selected, anchor: .top)
                SideScrollBar(scroll: side)
            }
        }
        .onAppear {
            side.show(selected)
            listen(active)
        }
        .onChange(of: active) { listen(active) }
        .onChange(of: selected) { side.show(selected) }
        .onDisappear { listen(false) }
    }

    private func listen(_ on: Bool) {
        if on {
            side.start()
            selecting.start()
        } else {
            side.stop()
            selecting.stop()
        }
    }

    private func isOpen(_ change: Change) -> Bool {
        let startsFolded = foldGenerated && isGenerated(change)
        return toggled.contains(change.filename) == startsFolded
    }

    private func header(_ change: Change) -> some View {
        let open = isOpen(change)
        return HStack(spacing: Space.s) {
            FoldButton(open: open) {
                if !toggled.insert(change.filename).inserted { toggled.remove(change.filename) }
            }

            PathLabel(path: change.filename).help(pathHelp(change))
            DiffStat(added: change.additions, removed: change.deletions)
            switch change.status {
            case "added": Tag("New", .mint)
            case "removed": Tag("Deleted", .coral)
            case "renamed": Tag("Renamed")
            default: EmptyView()
            }

            if isGenerated(change) { Tag("Generated") }
            Spacer(minLength: Space.s)
            if change.status != "removed" {
                Button("Whole file") { self.open(change.filename) }.buttonStyle(StudioButton(small: true))
                    .shownOnHover(always: selected == change.filename)
            }
        }
        .padding(.leading, Space.s)
        .padding(.trailing, Space.m)
        .frame(height: 44)
        .background(Color.surface)
        .edge(.bottom, headerLine(open: open))
        .hoverScope()
    }

    private func pathHelp(_ change: Change) -> String {
        if let previous = change.previous_filename { return "\(previous) → \(change.filename)" }
        return change.filename
    }

    private func headerLine(open: Bool) -> Color {
        if open { return .border }
        return .clear
    }
}

// MARK: Reading git

extension LocalGit {
    /// Reads `git diff --raw -p -z`: first a list of files, then their patches in the same order.
    static func parse(_ output: String) throws -> [Change] {
        var fields = output.split(separator: "\0", omittingEmptySubsequences: false)[...]
        var files: [(status: Character, path: String, old: String?)] = []
        while let info = fields.first, info.hasPrefix(":") {
            guard let status = info.split(separator: " ").last?.first, fields.count > 2 else {
                throw ReviewError("Git returned a list Potoo can’t read.")
            }

            fields = fields.dropFirst()
            // A renamed or copied file has its old path first.
            var old: String?
            if status == "R" || status == "C" { old = String(fields.removeFirst()) }
            let path = String(fields.removeFirst())
            files.append((status, path, old))
        }

        // One empty field separates the list from the patches.
        fields = fields.dropFirst()
        // Inside a patch every line starts with a space, +, - or @, so this can only be the start of a file.
        var patches: [[Substring]] = []
        for line in fields.joined(separator: "\0").utf8.split(separator: 10).map(Substring.init) {
            if line.hasPrefix("diff --git ") {
                patches.append([])
            } else if !patches.isEmpty {
                patches[patches.count - 1].append(line)
            }
        }

        var next = 0
        return try files.map { file in
            // A file that became a link, or the reverse, comes as a deletion and an addition.
            var count = 1
            if file.status == "T" { count = 2 }
            guard next + count <= patches.count else {
                throw ReviewError("The files changed while git was reading them.")
            }

            let lines = patches[next..<next + count].flatMap { $0.drop { !$0.hasPrefix("@@") } }
            next += count
            return change(file.path, status: statusName(file.status), old: file.old, lines: lines)
        }
    }

    /// Git's status letter in the words GitHub uses.
    private static func statusName(_ letter: Character) -> String {
        switch letter {
        case "A", "C": return "added"
        case "D": return "removed"
        case "R": return "renamed"
        default: return "modified"
        }
    }

    private static func change(_ path: String, status: String, old: String?, lines: [Substring]) -> Change {
        var patch: String?
        if !lines.isEmpty { patch = lines.joined(separator: "\n") }
        return Change(
            sha: nil,
            filename: path,
            status: status,
            previous_filename: old,
            additions: lines.count { $0.hasPrefix("+") },
            deletions: lines.count { $0.hasPrefix("-") },
            patch: patch
        )
    }

    /// New files that git doesn't know yet, as patches that only add lines.
    static func untracked(_ paths: [String], in root: URL) -> [Change] {
        // ponytail: past 8 MB in total, new files are listed without their text.
        var budget = 8_000_000
        return paths.map { path in
            // Git ends another repository inside this one with a slash.
            guard !path.hasSuffix("/") else {
                return change(String(path.dropLast()), status: "added", old: nil, lines: [])
            }

            let url = root.appendingPathComponent(path)
            let info = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard info?.isRegularFile == true, let size = info?.fileSize, size > 0, size <= min(2_000_000, budget),
                let data = try? Data(contentsOf: url), !data.contains(0)
            else { return change(path, status: "added", old: nil, lines: []) }
            budget -= size
            var rows = String(decoding: data, as: UTF8.self).utf8.split(separator: 10, omittingEmptySubsequences: false)
                .map(Substring.init)
            let ended = rows.last?.isEmpty == true
            if ended { rows.removeLast() }
            var lines = ["@@ -0,0 +1,\(rows.count) @@"] + rows.map { "+" + $0 }
            if !ended { lines.append("\\ No newline at end of file") }
            return change(path, status: "added", old: nil, lines: lines.map { $0[...] })
        }
    }
}
