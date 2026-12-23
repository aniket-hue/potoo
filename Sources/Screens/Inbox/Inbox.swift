import SwiftUI

/// The window's main screen: the PR list, the open PR tabs and the code viewer.
struct Inbox: View {
    /// The row under the mouse. A class, so moving the mouse does not draw the screen again.
    final class Pointer { var row: String? }
    enum Field { case search, name }
    @ViewState var store = InboxStore()
    @ViewState var pointer = Pointer()
    @ViewState var cursor: String?
    @FocusState var focus: Field?
    @ViewState var accessories: [String: HeaderAccessory] = [:]

    // The open dropdown
    @ViewState var adding = false
    @ViewState var editing: Condition?
    @ViewState var menu: String?
    @ViewState var requestID: String?
    @ViewState var targets: [Pull] = []
    @ViewState var requestBusy = false

    // The code viewer
    @ViewState var viewer = false
    @ViewState var viewerOpened = false
    @ViewState var picking = false
    @ViewState var viewerName = ""
    @ViewState var viewerChoosing = false
    @ViewState var viewerRefresh = 0

    @AppStorage("accountRevision") private var accountRevision = ""
    @AppStorage("lastRepo") var lastRepo = ""
    @AppStorage("inboxSidebarWidth") private var sidebarWidth = 272.0
    @AppStorage("appearance") private var appearance = "Dark"
    @AppStorage("refreshMinutes") private var refreshMinutes = 0
    @AppStorage("dockBadge") private var dockBadge = false

    private var taskID: String {
        "\(store.searchKey)-\(store.page)-\(store.refresh)-\(accountRevision)"
    }

    /// Nil while the list is off screen, so it doesn't load there.
    private var visibleTaskID: String? {
        if viewer || store.current != nil { return nil }
        return taskID
    }

    private var badge: String? {
        guard dockBadge, let count = store.counts[Filter.toReview.id], count > 0 else { return nil }
        return "\(count)"
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ZStack {
                reviewContent
                    .shown(!viewer)
                if viewerOpened {
                    Viewer(
                        picking: $picking,
                        viewerName: $viewerName,
                        choosing: $viewerChoosing,
                        refresh: viewerRefresh
                    )
                    .shown(viewer)
                }
            }.animation(Motion.page, value: viewer)
                .overlay(alignment: .bottomLeading) {
                    ModeDock(viewer: $viewer)
                        .disabled(requestBusy)
                        .padding(.leading, Space.m)
                        .padding(.bottom, Size.footer + Space.m)
                        .covered(viewer && viewerChoosing)
                        .animation(Motion.quick, value: viewerChoosing)
                }
        }
        .onChange(of: viewer) {
            viewerOpened = true
            focus = nil
            NSApp.keyWindow?.makeFirstResponder(nil)
        }
        .background {
            shortcuts.opacity(0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas)
        .font(.geist())
        .tint(.studioAccent)
        .ignoresSafeArea(.container, edges: .top)
        .preferredColorScheme(theme(appearance))
        .task(id: "\(accountRevision)-\(store.refresh)") { await store.loadAccount() }
        .task(id: "\(accountRevision)-\(store.refresh)") { await store.loadNotices() }
        .onChange(of: store.groups) { store.saveGroups() }
        .onChange(of: store.saved) { store.saveFilters() }
        .onChange(of: store.filter) { old, new in
            // The name alone can change without a new search.
            let searchChanged =
                old.query != new.query || old.state != new.state || old.order != new.order
                || old.conditions != new.conditions
            if searchChanged {
                cursor = nil
                pointer.row = nil
                store.searchChanged()
            }
        }
        .onChange(of: accountRevision) {
            store.accountChanged()
            viewerRefresh += 1
        }
        .onChange(of: store.tab) { if store.tab == nil { store.applyFilters() } }
        .onChange(of: store.tabs.map(\.id)) { PullTab.save(store.tabs) }
        .task(id: "\(accountRevision)-\(store.refresh)") {
            await store.loadCounts(listOnScreen: !viewer && store.current == nil)
        }
        .task(id: refreshMinutes) {
            while refreshMinutes > 0 {
                try? await Task.sleep(for: .seconds(refreshMinutes * 60))
                if Task.isCancelled { return }
                // A reload clears checked rows and goes back to page 1, so wait for a quiet moment.
                let busy =
                    !store.selected.isEmpty || store.page > 1 || openDropdown != nil || requestBusy || store.loading
                if !busy { store.refresh += 1 }
            }
        }
        .onChange(of: badge, initial: true) { NSApp.dockTile.badgeLabel = badge }
        .task(id: visibleTaskID) {
            guard !viewer, store.current == nil, store.completed != taskID else { return }
            await store.load(for: taskID)
        }
        .onAppear { DispatchQueue.main.async { NSApp.keyWindow?.makeFirstResponder(nil) } }
    }

    private var reviewContent: some View {
        VStack(spacing: 0) {
            if !store.tabs.isEmpty {
                TabStrip(tabs: store.tabs, selected: store.tab, select: select, close: close).disabled(requestBusy)
            }

            ZStack {
                inbox.shown(store.tab == nil)
                ForEach(store.tabs.filter(\.visited)) { item in
                    Review(
                        pr: item.pull,
                        pulls: store.pulls,
                        cache: store.cache,
                        start: item.start,
                        me: store.me?.login,
                        open: { open($0) },
                        search: { term in
                            select(nil)
                            choose(.search(term))
                        },
                        changed: { store.reload() },
                        unsent: { store.setUnsent(item.id, $0) }
                    )
                    .equatable()
                    .id("\(item.id)-\(item.version)")
                    .onPreferenceChange(HeaderAccessoryKey.self) { accessories[item.id] = $0 }
                    .shown(store.tab == item.id)
                }

                // Going into a PR fades. Between PRs it is instant, since that repeats all day.
            }.animation(Motion.page, value: store.tab == nil)
        }.animation(Motion.quick, value: store.tabs.isEmpty)
    }

    private var inbox: some View {
        VStack(spacing: 0) {
            StudioSplit(width: $sidebarWidth, minimumDetail: 800) {
                InboxSidebar(
                    store: store,
                    choose: choose,
                    edit: { item in
                        choose(item)
                        focus = .name
                    },
                    openNotices: openNotices
                )
            } detail: {
                VStack(spacing: 0) {
                    if store.showNotices {
                        NoticeList(
                            notices: store.notices,
                            error: store.noticeError,
                            opening: store.openingNotice,
                            open: { notice in
                                store.openNotice(notice) { pr, page in open(pr, on: page) }
                            },
                            markRead: store.markRead
                        )
                    } else {
                        editor
                        table
                    }
                }
            }

            InboxFooter(store: store)
        }.onKeyPress { key in handle(key) }
            .dropdownLayer(openDropdown, trailing: requestID != nil, close: closeDropdown) { dropdown($0) }
    }

    func choose(_ item: Filter) {
        store.choose(item)
        focus = nil
    }

    private func openNotices() {
        closeDropdown()
        focus = nil
        cursor = nil
        store.showNotices = true
        Task { await store.loadNotices() }
    }

    func reload() {
        if viewer {
            viewerRefresh += 1
        } else if let tab = store.tab {
            rebuild(tab)
        } else {
            store.reload()
        }
    }
}

private extension View {
    /// Hides a screen but keeps it alive, with its scroll place and everything typed in it.
    func shown(_ visible: Bool) -> some View {
        var amount = 0.0
        if visible { amount = 1 }
        return opacity(amount)
            .disabled(!visible)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}
