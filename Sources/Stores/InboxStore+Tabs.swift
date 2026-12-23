import SwiftUI

extension InboxStore {
    func addTab(_ pr: Pull, on page: String) {
        if let index = tabs.firstIndex(where: { $0.id == pr.id }) {
            // Opened for a conversation, so read it again: the new comment is not in the old screen.
            if page != "Files" {
                tabs[index].start = page
                if tabs[index].visited { rebuildTab(pr.id) }
            }
        } else {
            tabs.append(PullTab(pr, start: page))
        }
    }

    func showTab(_ id: String?) {
        if let index = tabs.firstIndex(where: { $0.id == id }) { tabs[index].visited = true }
        tab = id
    }

    /// Unsent text stays on this Mac, so opening the PR again brings it back.
    /// Returns the tab to show now, or nil for the inbox.
    func removeTab(_ id: String) -> String? {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return tab }
        tabs.remove(at: index)
        guard tab == id else { return tab }
        if tabs.isEmpty { return nil }
        return tabs[min(index, tabs.count - 1)].id
    }

    /// Builds the tab's screen again, which reads the PR again.
    func rebuildTab(_ id: String) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs[index].version += 1
    }

    func setUnsent(_ id: String, _ count: Int) {
        guard let index = tabs.firstIndex(where: { $0.id == id }), tabs[index].unsent != count else { return }
        tabs[index].unsent = count
    }
}
