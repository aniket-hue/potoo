import SwiftUI

extension InboxStore {
    /// Shows the search rows first, then fills in checks, reviewers and changed files.
    func load(for request: String) async {
        completed = ""
        let key = searchKey as NSString
        let first = page == 1
        var previous: [Pull] = []
        if !first { previous = Array(pulls.prefix(pageStart)) }
        let cached = cache.pages.object(forKey: key)
        error = nil
        warning = nil
        loading = true
        if first {
            selected = []
            display(cached?.items ?? [])
            total = cached?.total ?? 0
        }

        defer {
            if !Task.isCancelled {
                loading = false
                completed = request
            }
        }

        guard !query.isEmpty else { return }
        do {
            let list = try await GitHub.inbox(query, sort: filter.order, page: page)
            try Task.checkCancellation()
            let seen = Set(previous.map(\.id))
            var items = list.items.filter { !seen.contains($0.id) && $0.url.pathComponents.contains("pull") }
            total = list.total_count
            lastSync = Date()
            // The sidebar counts a preset as it was made, not after an edit.
            let isEditedPreset = Filter.presets.contains { $0.id == filter.id && $0.query != query }
            if !isEditedPreset { counts[filter.id] = total }
            if items.isEmpty {
                display(previous)
                if first { cache.pages.removeObject(forKey: key) }
                return
            }

            let wantsPaths = filter.conditions.contains { $0.id == "path" }
            // Publish the search rows before requesting checks and reviewer metadata.
            if !first || cached == nil || filter.local.isEmpty {
                if first, let cached {
                    for i in items.indices {
                        let old = cached.items.first { $0.id == items[i].id }
                        if let old, old.updatedAt == items[i].updatedAt { items[i].details = old.details }
                    }
                }

                display(previous + items)
            }

            let detail = try? await GitHub.details(items, includeFiles: wantsPaths)
            try Task.checkCancellation()
            let missing = addDetails(detail, to: &items, wantsPaths: wantsPaths)
            display(previous + items)
            for i in missing {
                if let paths = try await allPaths(of: items[i]) {
                    items[i].paths = paths
                } else {
                    warning = "Some file lists were incomplete. Those PRs are excluded."
                }

                try Task.checkCancellation()
                display(previous + items)
            }

            if first { cache.pages.setObject(ReadCache.Page(items, total: total), forKey: key) }
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    /// Returns the rows whose list of changed files is still incomplete.
    private func addDetails(_ detail: [String: Details]?, to items: inout [Pull], wantsPaths: Bool) -> [Int] {
        var missing: [Int] = []
        for i in items.indices {
            guard let value = detail?[items[i].id] else {
                warning = "Some PR details are unavailable. In-app filters omit unknown results."
                continue
            }

            items[i].details = value
            guard wantsPaths else { continue }
            if let files = value.files?.nodes, files.count == value.changedFiles {
                items[i].paths = files.map(\.path)
            } else {
                missing.append(i)
            }
        }

        return missing
    }

    /// Every changed file, or nil when the list is cut short or the PR changed while it loaded.
    private func allPaths(of pr: Pull) async throws -> [String]? {
        guard let value = pr.details else { return nil }
        let files: [Change]? = try? await GitHub.pages(pr.endpoint + "/files")
        try Task.checkCancellation()
        guard let files, files.count == value.changedFiles, let live = try? await GitHub.snapshot(pr),
            live.head.sha == value.headRefOid, live.base.sha == value.baseRefOid
        else { return nil }
        return files.map(\.filename)
    }

    func loadAccount() async {
        var user: Account.User?
        if Token.exists { user = try? await GitHub.account().user }
        if !Task.isCancelled { me = user }
    }

    /// The open list counts itself, but only while it is on screen.
    func loadCounts(listOnScreen: Bool) async {
        for preset in Filter.presets {
            let countsItself = listOnScreen && preset.query == query
            if countsItself { continue }
            let result = try? await GitHub.inbox(preset.query, sort: .updated, page: 1, limit: 1)
            if Task.isCancelled { return }
            if let result { counts[preset.id] = result.total_count }
        }
    }
}
