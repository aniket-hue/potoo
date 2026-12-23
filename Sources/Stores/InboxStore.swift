import SwiftUI

/// The inbox's data and actions: the list, its filters, the notifications and the open tabs.
// SwiftUI may build extra copies and drop them, so creating one only reads saved settings.
@MainActor @Observable final class InboxStore {
    var filter = Filter.starting
    var search = ""
    var saved = Filter.load()
    var groups = InboxStore.savedGroups()

    // The list
    var pulls: [Pull] = []
    var results: [Pull] = []
    var stack: (parents: [String: Pull], depths: [String: Int]) = ([:], [:])
    var selected = Set<String>()
    var page = 1
    var pageStart = 0
    var total = 0
    var loading = false
    var error: String?
    var warning: String?
    var lastSync: Date?
    /// Goes up to load everything again.
    var refresh = 0
    /// The last request that finished, so coming back to the list does not load it again.
    var completed = ""
    let cache = ReadCache()

    // Around the list
    var me: Account.User?
    var counts: [UUID: Int] = [:]
    var suggestions: [String] = []

    // Notifications
    var showNotices = false
    var notices: [GitHubNotice]?
    var noticeError: String?
    var openingNotice: String?

    // Open PRs
    var tabs = PullTab.saved()
    /// The tab on screen, or nil for the inbox.
    var tab: String?

    var current: Pull? { tabs.first { $0.id == tab }?.pull }
    var query: String { filter.query }

    var searchKey: String {
        "\(query)\n\(filter.order.rawValue)-\(filter.conditions.contains { $0.id == "path" })"
    }

    private static func savedGroups() -> [ReviewerGroup] {
        guard let data = UserDefaults.standard.data(forKey: "groups"),
            let groups = try? JSONDecoder().decode([ReviewerGroup].self, from: data)
        else { return [] }
        return groups
    }

    func applyFilters() {
        let rules = filter.local
        let list = Stack.arrange(pulls.filter { pr in filter.shows(pr) && rules.allSatisfy { $0.matches(pr) } })
        results = list.pulls
        stack = (list.parents, list.depths)
    }

    func display(_ items: [Pull]) {
        pulls = items
        suggestions = Set(items.compactMap { $0.author?.login.lowercased() }).sorted()
        applyFilters()
    }

    /// A changed search starts again from the first page with nothing checked.
    func searchChanged() {
        page = 1
        selected = []
        applyFilters()
    }

    func reload() {
        page = 1
        refresh += 1
    }

    func loadNextPage() {
        pageStart = pulls.count
        page += 1
    }

    /// Another GitHub account must not see the last one's data.
    func accountChanged() {
        cache.clear()
        counts = [:]
        notices = nil
        noticeError = nil
        display([])
        page = 1
    }

    func toggle(_ pr: Pull) {
        if selected.contains(pr.id) {
            selected.remove(pr.id)
        } else {
            selected.insert(pr.id)
        }
    }

    func choose(_ item: Filter) {
        showNotices = false
        filter = item
        search = item.text
        page = 1
    }

    func saveFilter() {
        var item = filter
        let isPreset = Filter.presets.contains { $0.id == item.id }
        if isPreset { item.id = UUID() }
        if let index = saved.firstIndex(where: { $0.id == item.id }) {
            saved[index] = item
        } else {
            saved.append(item)
        }

        choose(item)
    }

    func update(_ condition: Condition) {
        if let index = filter.conditions.firstIndex(where: { $0.id == condition.id }) {
            filter.conditions[index] = condition
        } else {
            filter.conditions.append(condition)
        }

        filter.settleDrafts()
    }

    func saveFilters() {
        if let data = try? JSONEncoder().encode(saved) { UserDefaults.standard.set(data, forKey: "filters") }
    }

    func saveGroups() {
        if let data = try? JSONEncoder().encode(groups) { UserDefaults.standard.set(data, forKey: "groups") }
    }
}
