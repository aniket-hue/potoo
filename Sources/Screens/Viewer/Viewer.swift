import SwiftUI

struct Viewer: View {
    @Binding var picking: Bool
    @Binding var viewerName: String
    /// A bottom bar menu is open, so the floating switch has to make room.
    @Binding var choosing: Bool
    let refresh: Int
    @AppStorage("viewerSelection") var selection = ""
    @AppStorage("viewerSidebarWidth") private var sidebarWidth = 280.0
    /// Shows uncommitted changes instead of all files.
    @AppStorage("viewerChanges") var showChanges = true
    @AppStorage("sidebarHidden") private var sidebarHidden = false
    @ViewState var changes: [Change]?
    @ViewState var changesError: String?
    @ViewState var changeTree = ChangeTree([])
    @ViewState var folded = Set<String>()
    @ViewState var changed: String?
    @ViewState var repos = Repository.saved()
    @ViewState var tree: Worktree?
    @ViewState var switching = false
    @ViewState private var menu: WorktreeMenu.Kind?
    @ViewState var checkoutVersion = 0
    @ViewState var checkoutError: String?
    @ViewState var gitError: String?
    @ViewState var source: FileSource?
    @ViewState var previews = PreviewCache()
    @Environment(\.isEnabled) var enabled
    @ViewState private var loadedKey = ""
    @ViewState var active: Repository?
    @ViewState var error: String?
    @ViewState var filter = ""
    @ViewState var files: [Entry] = []
    @ViewState var selected: String?
    @FocusState var focus: Bool

    var repo: Repository? { repos.first { $0.id == selection } ?? repos.first }

    private var key: String {
        "\(repo?.id ?? "")\n\(repo?.worktree?.path ?? "")\n\(refresh)\n\(checkoutVersion)"
    }

    /// Changes need git, so a plain folder always shows its files.
    var diffing: Bool { showChanges && tree != nil }

    private var filesTitle: String {
        guard diffing else { return repo?.name ?? "Files" }
        guard let changes else { return "Uncommitted changes" }
        return "\(changes.count) uncommitted \(plural("file", changes.count))"
    }

    private var changesKey: String {
        guard enabled, diffing, let tree else { return "" }
        return key + "\n" + tree.id
    }

    private var loadKey: String {
        if enabled { return key }
        return ""
    }

    /// While the changes are on screen the search is for them, not for the browser under them.
    private var browserFilter: Binding<String> {
        if diffing { return .constant("") }
        return $filter
    }

    private var emptyTitle: String {
        if repo == nil { return "Open a local folder" }
        return "Choose a file"
    }

    private var withoutGit: Bool { tree == nil && source != nil }

    var body: some View {
        screen
            .task(id: changesKey) { await watchChanges() }
            .onChange(of: changes) { arrange() }
            .onChange(of: filter) { arrange() }
            .onChange(of: showChanges) { filter = "" }
            // The window puts the cursor in the search field by itself, a moment after Viewer shows.
            .task(id: enabled) {
                try? await Task.sleep(for: .milliseconds(100))
                if !Task.isCancelled { focus = false }
            }
    }

    private var screen: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ActivityBar(changes: $showChanges, hidden: $sidebarHidden, plainFolder: withoutGit)
                StudioSplit(width: $sidebarWidth, minimumDetail: 480, hidden: sidebarHidden) {
                    filePanel
                } detail: {
                    content
                }
            }

            footer
        }
        .dropdownLayer(menu?.rawValue, close: { menu = nil }) { choices($0) }
        .background { Button("") { openFolders() }.keyboardShortcut("o").opacity(0).accessibilityHidden(true) }
        .disabled(switching)
        .onChange(of: key) { menu = nil }
        .onChange(of: menu, initial: true) { choosing = menu != nil }
        .overlay {
            if switching {
                ProgressView("Switching branch…")
                    .controlSize(.small)
                    .font(.label)
                    .padding(Space.l)
                    .dropdownChrome()
            }
        }
        .alert(
            "Branch switch failed",
            isPresented: Binding(get: { checkoutError != nil }, set: { if !$0 { checkoutError = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(checkoutError ?? "")
        }
        .onChange(of: repo?.name, initial: true) { viewerName = repo?.name ?? "" }
        .onChange(of: repos) {
            if let data = try? JSONEncoder().encode(repos) { UserDefaults.standard.set(data, forKey: "viewerRepos") }
        }
        .task(id: loadKey) {
            guard enabled, key != loadedKey else { return }
            let requested = key
            loadedKey = ""
            await load()
            if !Task.isCancelled { loadedKey = requested }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            if let error {
                EmptyState(symbol: "folder", title: "Couldn’t open repository", detail: error)
            } else if diffing, let tree {
                LocalChanges(changes: changes, error: changesError, selected: $changed) { path in
                    openFile(Entry(path: path, type: "blob", sha: nil, size: nil))
                }.id(tree.id)
            } else if let source, let file = files.first(where: { $0.path == selected }) {
                FileTabs(files: files, selected: $selected, close: close)
                SourceFile(
                    source: source,
                    path: file.path,
                    sha: file.sha,
                    size: file.size,
                    cache: previews,
                    breadcrumb: true
                )
                .id(key + "\n" + file.path)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                EmptyState(symbol: "folder-open", title: emptyTitle) {
                    if repo == nil {
                        Button("Open folder") { openFolders() }
                            .buttonStyle(StudioButton(primary: true))
                            .help("Open folder  ⌘O")
                    } else {
                        Button("Find file") { picking = true }
                            .buttonStyle(StudioButton())
                            .help("Find file  ⌘P")
                    }
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        StudioFooter(always: true) {
            if let repo {
                barMenu(.repository, repo.name, path: repo.id)
                if let tree, tree.id == repo.root.path {
                    barMenu(.branch, tree.label, path: tree.id)
                    barMenu(.worktree, tree.root.lastPathComponent, path: tree.id)
                }
            }

            Spacer()
            KeyHint("⌘O", "Open folder")
            if repo != nil { KeyHint("⌘P", "Find file") }
            KeyHint("⌘R", "Refresh")
            HStack(spacing: Space.xs) {
                Symbol("lock")
                Text("Read-only")
            }
        }
    }

    private var filePanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: filesTitle)
                .padding(.horizontal, Space.s)
                .help(repo?.root.path ?? "")
            if let repo {
                FileSearch(text: $filter, focus: $focus) { picking = true }
                    .padding(.horizontal, Space.s)
                    .padding(.top, Space.xs)
                    .padding(.bottom, Space.s)
                if let gitError {
                    Notice(gitError, .coral).padding(.horizontal, Space.s)
                } else if tree == nil, source == .local(repo.folder) {
                    Notice("Open a Git repository root with ⌘O to switch worktrees and branches.").padding(
                        .horizontal,
                        Space.s
                    )
                }

                if let source {
                    // Stays alive under the changes: it owns the file picker and the open folders.
                    ZStack(alignment: .top) {
                        Browser(source: source, selected: selected, filter: browserFilter, picker: $picking) {
                            path,
                            item in
                            openFile(Entry(path: path, type: item.type, sha: item.sha, size: item.size))
                        }
                        .id(key)
                        .covered(diffing)
                        if diffing {
                            ChangeList(tree: changeTree, searching: !filter.isEmpty, folded: $folded, selected: changed)
                            { changed = $0 }
                        }
                    }
                } else if error == nil {
                    ProgressView()
                        .controlSize(.small)
                        .padding(Space.l)
                }
            }

            Spacer(minLength: 0)
        }
    }

    private func barMenu(_ kind: WorktreeMenu.Kind, _ value: String, path: String) -> some View {
        WorktreeMenu(kind: kind, value: value, path: path) {
            if menu == kind { menu = nil } else { menu = kind }
        }
    }

    @ViewBuilder private func choices(_ id: String) -> some View {
        if id == WorktreeMenu.Kind.repository.rawValue {
            RepositoryChoices(repos: repos, current: repo?.id) { item in
                menu = nil
                selection = item.id
            } remove: { item in
                remove(item)
            } open: {
                menu = nil
                openFolders()
            }
        } else if let kind = WorktreeMenu.Kind(rawValue: id), let repo, let tree {
            WorktreeChoices(kind: kind, repository: repo.folder, current: tree) { next, branch in
                menu = nil
                if let next { show(next, in: repo) } else { checkout(branch, in: tree, repo) }
            }
        }
    }

}
