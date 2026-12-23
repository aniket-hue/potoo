import SwiftUI

struct Review: View {
    let pr: Pull
    let pulls: [Pull]
    /// The page to land on.
    let start: String
    /// The signed-in login, once known.
    let me: String?
    let open: (Pull) -> Void
    let search: (String) -> Void
    /// How many comments and replies wait here, for the tab.
    let unsent: (Int) -> Void
    @ViewState var store: ReviewStore
    @Environment(\.isEnabled) var active
    @ViewState var instance = UUID()
    @ViewState var highlights = LineCache()
    @ViewState var hover = LineHover()
    @ViewState var side = SideScroll()
    @ViewState var selecting = CodeSelection()
    @ViewState var previews = PreviewCache()

    @ViewState var filter = ""
    @ViewState var allFiles = false
    /// Folders closed in the sidebar.
    @ViewState var folded = Set<String>()

    @ViewState var showFile = false
    @ViewState var entry: Entry?
    @ViewState var log: PullCheck?
    @ViewState var returned = false

    @ViewState var draft: Draft?
    @ViewState var reviewing = false
    @ViewState var verdict = Verdict.comment
    @ViewState var palette = false
    @ViewState var confirming = false
    @ViewState var confirmingMerge = false

    @AppStorage("diffLayout") var layout = DiffLayout.saved
    @AppStorage("foldViewed") var foldViewed = true
    @AppStorage("foldGenerated") var foldGenerated = true
    @AppStorage("advanceViewed") var advanceViewed = false
    @AppStorage("confirmApprove") var confirmApprove = true
    @AppStorage("reviewSidebarWidth") var sidebarWidth = 280.0
    @FocusState var focus: Bool
    /// Keeps J, K and V working after a tab switch.
    @FocusState var reading: Bool

    struct Draft: Identifiable {
        let id = UUID()
        let target: Target?
        var code: String?
        var editing: PendingNote?
        var restored = ""
        var outdated = false
    }

    init(
        pr: Pull,
        pulls: [Pull],
        cache: ReadCache,
        start: String,
        me: String?,
        open: @escaping (Pull) -> Void,
        search: @escaping (String) -> Void,
        changed: @escaping () -> Void,
        unsent: @escaping (Int) -> Void
    ) {
        self.pr = pr
        self.pulls = pulls
        self.start = start
        self.me = me
        self.open = open
        self.search = search
        self.unsent = unsent
        _store = ViewState(wrappedValue: ReviewStore(pr: pr, cache: cache, changed: changed))
    }

    var body: some View {
        Group {
            if let snapshot = store.snapshot {
                review(snapshot)
            } else if let error = store.error {
                EmptyState(symbol: "cancel", title: "Couldn’t load review", detail: error)
            } else {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Only the sidebar: a file opened from "Browse all" is not in the changes and must stay open.
        .onChange(of: filter) { store.tree = ChangeTree(store.shown(matching: filter)) }
        .onChange(of: store.since) { showSince() }
        .onChange(of: store.selected) {
            if store.snapshot != nil, let selected = store.selected {
                UserDefaults.standard.set(selected, forKey: "left." + pr.id)
            }
        }
        .onChange(of: store.saved) { store.saved.save(pr) }
        .onChange(of: store.saved.count + store.pending.notes.count) { _, count in unsent(count) }
        .task(id: active) {
            if active { await store.checkOutdated() }
        }
        .task(id: active) {
            if active && !store.loadedComments { await load() }
        }
        .task(id: store.snapshot?.head.sha) {
            if store.snapshot != nil { await store.loadStanding() }
        }
        .task(id: store.snapshot?.head.sha) { await store.loadStack() }
        .task(id: "\(store.snapshot?.head.sha ?? "")-\(active)-\(store.checksRefresh)") {
            if store.snapshot != nil && active { await store.watchChecks() }
        }
        .onChange(of: store.pending) { store.pending.save(pr) }
    }

    private func load() async {
        if store.snapshot == nil {
            await store.loadChanges(start: start, foldViewed: foldViewed, foldGenerated: foldGenerated)
            guard let snapshot = store.snapshot else { return }
            if let comment = store.typed {
                draft = Draft(
                    target: comment.target,
                    code: store.code(for: comment.target),
                    restored: comment.text,
                    outdated: comment.sha != snapshot.head.sha
                )
            }
        }

        await store.loadComments()
    }

    private func showSince() {
        guard store.since, store.fresh == nil, let snapshot = store.snapshot, let sha = reviewed else {
            return store.arrange(matching: filter)
        }

        Task {
            await store.loadFresh(snapshot, after: sha)
            store.arrange(matching: filter)
        }
    }

    /// The review with everything that opens on top of it.
    private func review(_ snapshot: Snapshot) -> some View {
        page(snapshot)
            .overlay { panels(snapshot) }
            .preference(key: HeaderAccessoryKey.self, value: header(snapshot))
            .sheet(isPresented: $palette) {
                JumpMenu(changes: store.changes, pulls: pulls, select: select, open: open, search: search) {
                    run($0, snapshot)
                }
            }
            .confirmationDialog(
                "Approve \(pr.id) at \(snapshot.head.sha.prefix(7))?",
                isPresented: $confirming,
                titleVisibility: .visible
            ) {
                Button("Approve on GitHub") { store.approve(snapshot) }
                if let next = store.unread.first { Button("Go to the next unread file") { select(next) } }
            } message: {
                Text(store.unreadNote)
            }
            .confirmationDialog(
                "Squash and merge \(pr.id) into \(snapshot.base.ref)?",
                isPresented: $confirmingMerge,
                titleVisibility: .visible
            ) {
                Button("Squash and merge") { store.merge(snapshot) }
            } message: {
                Text(store.mergeSummary(snapshot))
            }
            .alert(
                "GitHub did not confirm \(pr.id)",
                isPresented: Binding(get: { !store.actionError.isEmpty }, set: { _ in store.actionError = "" })
            ) {
                Button("OK") { store.actionError = "" }
            } message: {
                Text(store.actionError)
            }
            .onKeyPress { press($0) }
    }
}

/// Everything a review shows from outside. Without this, moving the pointer in the inbox would redraw every open tab.
extension Review: Equatable {
    static func == (a: Review, b: Review) -> Bool {
        a.pr.id == b.pr.id && a.start == b.start && a.me == b.me
            && a.pulls.map(\.id) == b.pulls.map(\.id)
    }
}
