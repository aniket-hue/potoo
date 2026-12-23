import SwiftUI

extension Review {
    func files(_ snapshot: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: filesTitle) {
                Button(browseTitle) {
                    allFiles.toggle()
                    filter = ""
                }
                .buttonStyle(.plain)
                .font(.geist(.caption, .medium))
                .foregroundStyle(Color.link)
            }.padding(.horizontal, Space.s)
            FileSearch(text: $filter, focus: $focus)
                .padding(.horizontal, Space.s)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.s)
            if allFiles {
                Browser(
                    source: .github(snapshot.head.repo?.full_name ?? pr.repo, snapshot.head.sha),
                    selected: store.selected,
                    filter: $filter
                ) { path, file in
                    store.section = "Files"
                    store.selected = path
                    entry = file
                    showFile = true
                }
            } else {
                if snapshot.changed_files > store.changes.count {
                    Notice("GitHub returned \(store.changes.count) of \(snapshot.changed_files) changes.", .amber)
                        .padding(
                            .horizontal,
                            Space.s
                        )
                }

                ChangeList(
                    tree: store.tree,
                    searching: !filter.isEmpty,
                    folded: $folded,
                    selected: store.selected,
                    highlighted: store.section == "Files",
                    viewed: store.viewed,
                    select: select
                )
            }

            if !store.stack.isEmpty {
                VStack(alignment: .leading, spacing: 1) {
                    SectionHeader(title: "Stack") {
                        Text("Merge from the top")
                            .font(.geist(.caption))
                            .foregroundStyle(Color.muted)
                    }

                    ThinScroll {
                        VStack(spacing: 1) {
                            ForEach(store.stack) { item in
                                ListRow(
                                    title: "#\(item.number)  \(item.title)",
                                    symbol: "pull-request",
                                    indent: CGFloat(min(item.depth, 5)) * Space.m,
                                    selected: item.number == pr.number
                                ) { store.openStacked(item, pulls: pulls, open: open) }.help(item.title)
                            }
                        }
                    }.frame(height: CGFloat(min(4, store.stack.count)) * (Size.control + 1))
                }
                .padding(Space.s)
                .edge(.top)
            }

            VStack(alignment: .leading, spacing: 1) {
                SectionHeader(title: "Pull request")
                nav("Files", "code", store.changes.count)
                nav("Conversation", "chat-bubble", store.conversationCount)
                checksRow
                nav("Commits", "commit", snapshot.commits)
                nav("Description", "description", 0)
            }
            .padding(Space.s)
            .edge(.top)
        }
    }

    var checksRow: some View {
        ListRow(title: "Checks", symbol: "verified", selected: store.section == "Checks") {
            log = nil
            store.section = "Checks"
        } trailing: {
            // Sorted worst first, so the first one speaks for all.
            if let checks = store.checks, let worst = checks.first {
                let count = checks.count { $0.state == worst.state }
                if worst.state == .failed || worst.state == .running { Text("\(count)") }
                Symbol(worst.symbol.name).foregroundStyle(worst.symbol.tint)
            }
        }
    }

    func nav(_ title: String, _ symbol: String, _ count: Int) -> some View {
        ListRow(title: title, symbol: symbol, selected: store.section == title) {
            store.section = title
        } trailing: {
            if count > 0 { Text("\(count)") }
        }
    }

    var filesTitle: String {
        if allFiles { return "All files" }
        return "\(store.shown.count) changed \(plural("file", store.shown.count))"
    }

    var browseTitle: String {
        if allFiles { return "Show changes" }
        return "Browse all"
    }
}
