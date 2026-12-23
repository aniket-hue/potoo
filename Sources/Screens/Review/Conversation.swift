import SwiftUI

/// Every comment, thread and review of the PR.
struct Conversation: View {
    let pr: Pull
    let snapshot: Snapshot
    @Bindable var store: ReviewStore
    let select: (String) -> Void
    let comment: () -> Void

    /// PR comments and inline threads in one timeline, oldest first, like GitHub.
    private var timeline: [(note: Note, inline: Bool)] {
        var items: [(note: Note, inline: Bool)] = []
        for note in store.discussion + store.reviews { items.append((note, false)) }
        for note in store.notes.all where note.in_reply_to_id == nil { items.append((note, true)) }
        return items.sorted { $0.note.created_at < $1.note.created_at }
    }

    var body: some View {
        let timeline = timeline
        PageHeader(title: "Conversation", detail: "\(store.conversationCount)") {
            Button("Comment", action: comment)
                .buttonStyle(StudioButton())
                .disabled(snapshot.state != "open")
        }

        if timeline.isEmpty { Text("No comments yet.").font(.label).foregroundStyle(Color.muted) }
        ForEach(timeline, id: \.note.node_id) { item in
            if item.inline {
                thread(item.note)
            } else {
                NoteView(note: item.note).card()
            }
        }
    }

    /// One card: where it is, the code, then the thread.
    private func thread(_ note: Note) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let path = note.path {
                Button {
                    select(path)
                } label: {
                    HStack(spacing: Space.s) {
                        PathLabel(path: path)
                        if let line = note.lineLabel {
                            Text(line)
                                .font(.numeric)
                                .foregroundStyle(Color.muted)
                                .fixedSize()
                        }

                        Spacer(minLength: Space.s)
                        Symbol("chevron-right").foregroundStyle(Color.muted)
                    }
                    .padding(.horizontal, Space.m)
                    .frame(height: Size.header)
                    .background(Color.surface)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Open in the diff")
                .edge(.bottom)
            }

            ThreadCode(note: note)
            InlineThread(
                pr: pr,
                sha: snapshot.head.sha,
                root: note,
                replies: store.notes.replies[note.id] ?? [],
                thread: store.threads[note.node_id],
                drafts: $store.drafts,
                sent: { store.notes.append($0) }
            ) {
                store.threads[note.node_id]?.isResolved = true
            }
        }.card()
    }
}
