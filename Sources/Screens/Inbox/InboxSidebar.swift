import SwiftUI

struct InboxSidebar: View {
    @Bindable var store: InboxStore
    let choose: (Filter) -> Void
    /// Chooses the filter and starts renaming it.
    let edit: (Filter) -> Void
    let openNotices: () -> Void

    var body: some View {
        ThinScroll {
            VStack(alignment: .leading, spacing: Space.l) {
                VStack(alignment: .leading, spacing: 1) {
                    SectionHeader(title: "Inbox")
                    ForEach(Filter.presets) { item in link(item, symbol: presetIcon(item)) }
                    ListRow(title: "Notifications", symbol: "notifications", selected: store.showNotices) {
                        openNotices()
                    } trailing: {
                        if let count = store.notices?.count, count > 0 { Text(noticeCount(count)) }
                    }
                }

                VStack(alignment: .leading, spacing: 1) {
                    SectionHeader(title: "My filters") {
                        IconButton(symbol: "add", help: "New filter", small: true) { edit(Filter()) }
                    }

                    if store.saved.isEmpty { Notice("No saved filters yet") }
                    ForEach(store.saved) { item in
                        link(item, symbol: "filter-list").contextMenu {
                            Button("Edit filter") { edit(item) }

                            Button("Delete filter", role: .destructive) { store.saved.removeAll { $0.id == item.id } }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 1) {
                    GroupList(groups: $store.groups, suggestions: store.suggestions)
                    if store.groups.isEmpty { Notice("Save people you often ask together") }
                }
            }
            .padding(.horizontal, Space.s)
            .padding(.bottom, Space.m)
        }
    }

    private func noticeCount(_ count: Int) -> String {
        if count == 50 { return "50+" }
        return "\(count)"
    }

    private func presetIcon(_ item: Filter) -> String {
        switch item.name {
        case "To review": return "rate-review"
        case "Mentioned": return "chat-bubble"
        default: return "person"
        }
    }

    private func link(_ item: Filter, symbol: String) -> some View {
        ListRow(title: item.name, symbol: symbol, selected: !store.showNotices && store.filter.id == item.id) {
            choose(item)
        } trailing: {
            if let count = store.counts[item.id], count > 0 { Text("\(count)") }
        }
    }
}
