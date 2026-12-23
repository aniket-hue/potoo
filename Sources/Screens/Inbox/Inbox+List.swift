import SwiftUI

extension Inbox {
    var table: some View {
        VStack(spacing: 0) {
            if let warning = store.warning {
                Notice(warning, .amber)
                    .padding(.horizontal, Space.s)
                    .edge(.bottom, .rowLine)
            }

            PullListHeader(store: store, requestSelected: requestSelected)
            ScrollViewReader { scroll in
                ThinScroll {
                    LazyVStack(spacing: 0) {
                        ForEach(store.results) { pr in
                            row(pr)
                        }

                        listEnd
                    }
                }.onChange(of: cursor) { if let cursor { scroll.scrollTo(cursor) } }
            }
        }
        .frame(maxHeight: .infinity)
        .focusable()
        .focusEffectDisabled()
    }

    private func row(_ pr: Pull) -> some View {
        PullRow(
            pr: pr,
            highlighted: cursor == pr.id,
            parent: store.stack.parents[pr.id],
            depth: store.stack.depths[pr.id] ?? 0,
            checked: Binding(
                get: { store.selected.contains(pr.id) },
                set: { _ in store.toggle(pr) }
            ),
            requesting: requestID == pr.id,
            open: { open(pr, background: NSEvent.modifierFlags.contains(.command)) },
            request: { request([pr], id: pr.id) }
        )
        .id(pr.id)
        .onHover { inside in
            if inside {
                pointer.row = pr.id
                if cursor != nil { cursor = nil }
            }
        }
    }

    /// What follows the rows: loading, an error, nothing found, or the next page.
    @ViewBuilder private var listEnd: some View {
        if store.loading && store.results.isEmpty {
            ForEach(0..<8, id: \.self) { _ in PullRowSkeleton() }
        }

        if let error = store.error {
            EmptyState(symbol: "cancel", title: "Couldn’t load pull requests", detail: error).padding(
                .top,
                48
            )
        } else if !store.loading && store.results.isEmpty {
            EmptyState(
                symbol: "search",
                title: "No pull requests match",
                detail: "Remove a condition, or click a value to change it."
            ).padding(.top, 48)
        }

        if store.total > store.page * 50 && !store.loading {
            if store.page < 20 {
                Button("Load next 50 · \(store.total) GitHub results") {
                    store.loadNextPage()
                }
                .buttonStyle(StudioButton())
                .padding(Space.l)
            } else {
                Notice("Narrow the query to see more results.").padding(Space.s)
            }
        }
    }
}
