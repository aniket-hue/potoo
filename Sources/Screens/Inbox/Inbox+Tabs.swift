import SwiftUI

extension Inbox {
    func open(_ pr: Pull, on page: String = "Files", background: Bool = false) {
        // A conversation builds an open PR's screen again, so its old header buttons go.
        if page != "Files" { accessories[pr.id] = nil }
        store.addTab(pr, on: page)
        guard !background else { return }
        lastRepo = pr.repo
        store.selected = []
        select(pr.id)
    }

    func select(_ id: String?) {
        guard !requestBusy else { return }
        closeDropdown()
        focus = nil
        NSApp.keyWindow?.makeFirstResponder(nil)
        store.showTab(id)
    }

    // SwiftUI can keep a shortcut's first action, so these two look up the tab when the key is pressed.
    func select(at index: Int) {
        // ⌘1 is the inbox, so the first PR is ⌘2.
        if index == 0 {
            select(nil)
        } else if index <= store.tabs.count {
            select(store.tabs[index - 1].id)
        }
    }

    func closeCurrent() {
        if let tab = store.tab { close(tab) }
    }

    func close(_ id: String) {
        let next = store.removeTab(id)
        accessories[id] = nil
        if next != store.tab { select(next) }
    }

    func rebuild(_ id: String) {
        // The old screen's buttons must not stay in the header while the new one loads.
        accessories[id] = nil
        store.rebuildTab(id)
    }
}
