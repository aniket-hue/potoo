import SwiftUI

extension Review {
    /// The sidebar, the open page and the key hints below them.
    func page(_ snapshot: Snapshot) -> some View {
        VStack(spacing: 0) {
            StudioSplit(width: $sidebarWidth, minimumDetail: 680) {
                files(snapshot)
            } detail: {
                VStack(spacing: 0) {
                    if store.outdated {
                        Notice("This PR has new commits. Press ⌘R to load them.", .amber)
                            .padding(.horizontal, Space.s)
                            .edge(.bottom)
                    }

                    if let commentError = store.commentError {
                        Notice(commentError, .amber)
                            .padding(.horizontal, Space.s)
                            .edge(.bottom)
                    }

                    if let viewedError = store.viewedError {
                        Notice(viewedError, .amber)
                            .padding(.horizontal, Space.s)
                            .edge(.bottom)
                    }

                    ZStack {
                        if store.section == "Checks", let log {
                            LogReader(pr: pr, check: log) { self.log = nil }
                                .id(log.id)
                                .transition(.opacity)
                        } else if store.section != "Files" {
                            overview(snapshot)
                                .id(store.section)
                                .transition(.opacity)
                        } else if showFile, let path = store.selected {
                            VStack(spacing: 0) { reader(path, snapshot: snapshot) }
                                .id(path)
                                .transition(.opacity)
                        } else {
                            diffs(snapshot).transition(.opacity)
                        }
                    }
                    .frame(maxHeight: .infinity)
                    .animation(Motion.quick, value: store.section)
                    .animation(Motion.quick, value: showFile)
                }
            }

            StudioFooter {
                KeyHint("J/K", "Next file")
                KeyHint("C", "Comment on line").help("Drag line numbers to comment on a range")
                KeyHint("⌘D", "Whole file")
                KeyHint("V", "Mark viewed")
                Spacer()
                Text("\(snapshot.head.ref) → \(snapshot.base.ref)")
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    @ViewBuilder func reader(_ path: String, snapshot: Snapshot) -> some View {
        let change = store.changes.first { $0.filename == path }
        HStack(spacing: Space.s) {
            PathLabel(path: path).help(path)
            Spacer(minLength: Space.s)
            if change != nil {
                Button("Show diff") { select(path) }
                    .buttonStyle(StudioButton())
                    .keyboardShortcut("d")
            }
        }.toolbarChrome()
        if let sha = entry?.sha ?? change?.sha {
            SourceFile(
                source: .github(snapshot.head.repo?.full_name ?? pr.repo, snapshot.head.sha),
                path: path,
                sha: sha,
                size: entry?.size,
                cache: previews
            )
        }
    }

    @ViewBuilder func overview(_ snapshot: Snapshot) -> some View {
        ThinScroll {
            LazyVStack(alignment: .leading, spacing: Space.m) {
                if store.section == "Commits" {
                    CommitList(pr: pr)
                } else if store.section == "Checks" {
                    CheckList(pr: pr, checks: store.checks, error: store.checksError, open: { log = $0 }) {
                        store.checksRefresh += 1
                    }
                } else if store.section == "Description" {
                    PullDescription(pr: pr, snapshot: snapshot)
                } else {
                    Conversation(pr: pr, snapshot: snapshot, store: store, select: select) { comment(on: nil) }
                }
            }
            .frame(maxWidth: 840, alignment: .leading)
            .padding(Space.xl)
            .frame(maxWidth: .infinity)
        }.background(Color.canvas)
    }
}
