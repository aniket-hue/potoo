import SwiftUI

extension Review {
    func diffs(_ snapshot: Snapshot) -> some View {
        VStack(spacing: 0) {
            // One layout switch for the whole diff, instead of a copy in every file header.
            HStack(spacing: Space.s) {
                Text("Changes")
                    .font(.geist(.body, .semibold))
                    .foregroundStyle(Color.text)
                    .fixedSize()
                DiffStat(
                    added: store.shown.reduce(0) { $0 + $1.additions },
                    removed: store.shown.reduce(0) { $0 + $1.deletions }
                )
                if reviewed != nil { sinceSwitch }
                Spacer()
                let done = store.shown.count { store.viewed.contains($0.filename) }
                ViewThatFits(in: .horizontal) {
                    ViewedProgress(done: done, total: store.shown.count)
                    Text("\(done) of \(store.shown.count) viewed")
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                        .fixedSize()
                }.padding(.trailing, Space.s)
                Segmented(options: DiffLayout.options, selection: $layout).fixedSize()
            }.toolbarChrome()
            ThinScroll {
                LazyVStack(alignment: .leading, spacing: Space.m) {
                    if store.since && store.shown.isEmpty {
                        if store.fresh == nil {
                            ProgressView()
                                .controlSize(.small)
                                .frame(maxWidth: .infinity)
                                .padding(Space.xl)
                        } else {
                            EmptyState(
                                symbol: "check",
                                title: "Nothing new to read",
                                detail:
                                    "There are new commits, but this PR’s own changes are the same as in your last review."
                            ).padding(.top, 48)
                        }
                    }

                    ForEach(store.shown, id: \.filename) { change in
                        VStack(spacing: 0) {
                            fileHeader(change)
                            if !store.collapsed.contains(change.filename) {
                                Diff(
                                    change: change,
                                    layout: layout,
                                    pr: pr,
                                    sha: snapshot.head.sha,
                                    cache: highlights,
                                    notes: $store.notes,
                                    threads: $store.threads,
                                    drafts: $store.drafts,
                                    pending: store.pending.notes.filter { $0.target.path == change.filename },
                                    edit: edit,
                                    remove: store.remove,
                                    hover: hover,
                                    scroll: side,
                                    selecting: selecting
                                ) { comment(on: $0) }
                                // The same file has other lines in each view, and a diff reads its lines once.
                                .id(store.since)
                                .transition(.opacity)
                            }
                        }
                        .card()
                        .id(change.filename)
                    }
                }.scrollTargetLayout().padding(Space.m)
            }
            .scrollPosition(id: $store.selected, anchor: .top)
            .focusable()
            .focusEffectDisabled()
            .focused($reading)
            SideScrollBar(scroll: side)
        }
        .onAppear {
            side.show(store.selected)
            listen(active)
        }
        .task {
            // The lists scroll only on a change, so go there once they are on screen.
            guard let resumed = store.resumed, !returned else { return }
            returned = true
            try? await Task.sleep(for: .milliseconds(100))
            if !Task.isCancelled, store.selected == store.changes.first?.filename { select(resumed) }
        }

        // A hidden tab must not answer ⌘C or a swipe meant for the one on screen.
        .onChange(of: active) { listen(active) }
        .onDisappear {
            side.stop()
            selecting.stop()
        }
        .onChange(of: store.selected) { side.show(store.selected) }
    }

    func listen(_ on: Bool) {
        guard on else {
            side.stop()
            selecting.stop()
            return
        }

        side.start()
        selecting.start()
        // The switch itself clears the focus, so take it once that is done.
        DispatchQueue.main.async { if draft == nil && !reviewing { reading = true } }
    }

    var sinceSwitch: some View {
        HStack(spacing: 6) {
            SelectBox(label: "New since your review", title: "New since your review", isOn: $store.since)
            Tag("Experimental")
        }
        .fixedSize()
        .padding(.leading, Space.s)
        .help(
            "Shows only lines that changed after your last review. It can miss context, so check the full diff before you approve."
        )
    }

    /// The commit you last reviewed, when the PR has moved on since.
    var reviewed: String? {
        guard let snapshot = store.snapshot, let sha = LastReview.commit(pr, reviews: store.reviews, me: me),
            sha != snapshot.head.sha
        else {
            return nil
        }

        return sha
    }
}
