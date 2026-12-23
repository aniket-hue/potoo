import SwiftUI

/// Shows the current repository, branch or worktree in the bottom bar and opens the list to change it.
struct WorktreeMenu: View {
    enum Kind: String { case repository = "Repository", worktree = "Worktree", branch = "Branch" }
    let kind: Kind
    let value: String
    let path: String
    let toggle: () -> Void
    @ViewState private var hovered = false

    private var symbol: String {
        switch kind {
        case .repository: return "repo"
        case .branch: return "branch"
        case .worktree: return "folder"
        }
    }

    private var textColor: Color {
        if hovered { return .text }
        return .soft
    }

    private var fill: Color {
        if hovered { return .high }
        return .clear
    }

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: Space.xs) {
                Symbol(symbol)
                Text(verbatim: value)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 280)
                    .fixedSize()
                Symbol("expand-more", 12)
            }
            .foregroundStyle(textColor)
            .padding(.horizontal, Space.s)
            .frame(height: Size.footer - Space.s)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.small))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .animation(Motion.hover, value: hovered)
        .padding(.horizontal, -Space.s)
        .help("\(kind.rawValue): \(value)\n\(path)")
        .accessibilityLabel("\(kind.rawValue), \(value)").dropdownAnchor(kind.rawValue)
    }
}

/// The list under a worktree or branch menu.
struct WorktreeChoices: View {
    let kind: WorktreeMenu.Kind
    let repository: URL
    let current: Worktree
    let select: (Worktree?, String) -> Void
    @ViewState private var search = ""
    @ViewState private var trees: [Worktree] = []
    @ViewState private var branches: [String] = []
    @ViewState private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PickerSearch(prompt: "Find \(kind.rawValue.lowercased())", text: $search)
            if let error {
                Notice(error, .coral).padding(Space.xs)
            } else if trees.isEmpty {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity)
                    .padding(Space.l)
            } else {
                ThinScroll {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if choices.isEmpty { Notice(emptyText) }
                        ForEach(choices) { item in
                            MenuRow(title: item.title, detail: item.detail, check: Check(item.tree?.id == current.id)) {
                                select(item.tree, item.title)
                            }.help(item.help)
                        }
                    }.padding(Space.xs)
                }.frame(height: listHeight)
                if kind == .branch {
                    Notice(
                        "Switching branches updates files in \(current.id). Submodules stay at their current commits."
                    )
                    .padding(Space.xs)
                    .edge(.top)
                }
            }
        }
        .foregroundStyle(Color.text)
        .frame(width: 460)
        .dropdownChrome()
        .task {
            do {
                let list = try await LocalGit.shared.worktrees(in: repository)
                guard list.contains(current) else {
                    throw ReviewError("This worktree changed. Press ⌘R to refresh.")
                }

                if kind == .branch { branches = try await LocalGit.shared.branches(in: repository) }
                trees = list
            } catch { self.error = error.localizedDescription }
        }
    }

    private var emptyText: String {
        if kind == .worktree { return "No matching worktrees" }
        return "No matching local branches"
    }

    private struct Choice: Identifiable {
        let id: String
        let title: String
        let detail: String
        let help: String
        let tree: Worktree?
    }

    private var choices: [Choice] {
        let all: [Choice]
        if kind == .worktree {
            all = trees.map { Choice(id: $0.id, title: $0.label, detail: short($0.id), help: $0.id, tree: $0) }
        } else {
            all = branches.map { branch in
                let tree = trees.first { $0.branch == branch }
                var detail = ""
                if let tree, tree.id != current.id { detail = "Open worktree · " + short(tree.id) }
                return Choice(id: branch, title: branch, detail: detail, help: tree?.id ?? branch, tree: tree)
            }
        }

        if search.isEmpty { return all }
        return all.filter {
            $0.title.localizedCaseInsensitiveContains(search) || $0.help.localizedCaseInsensitiveContains(search)
        }
    }

    // The list is lazy, so its height comes from the rows: it grows to about seven and then scrolls.
    private var listHeight: CGFloat {
        var rows: CGFloat = 0
        for choice in choices.prefix(12) {
            if choice.detail.isEmpty { rows += Size.control } else { rows += Size.tall }
        }

        return min(max(rows, Size.control) + Space.s, 344)
    }

    private func short(_ path: String) -> String { (path as NSString).abbreviatingWithTildeInPath }
}
