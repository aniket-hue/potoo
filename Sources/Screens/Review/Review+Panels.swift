import SwiftUI

extension Review {
    /// The comment panel or the review panel, over a dimmed review.
    func panels(_ snapshot: Snapshot) -> some View {
        ZStack {
            if draft != nil || reviewing { Color.black.opacity(0.45).transition(.opacity) }
            if let draft {
                Composer(
                    pr: pr,
                    sha: snapshot.head.sha,
                    target: draft.target,
                    code: draft.code,
                    lines: store.context(for: draft.target),
                    editing: draft.editing,
                    add: addToReview(draft, sha: snapshot.head.sha),
                    close: {
                        self.draft = nil
                        store.typed = nil
                    },
                    restored: draft.restored,
                    outdated: draft.outdated,
                    typed: { text in
                        // An edited comment already waits in the review.
                        if draft.editing == nil {
                            store.typed = .init(
                                target: draft.target,
                                sha: store.typed?.sha ?? snapshot.head.sha,
                                text: text
                            )
                        }
                    }
                ) { note in
                    if draft.target == nil { store.discussion.append(note) } else { store.notes.append(note) }
                }
                .id(draft.id)
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            } else if reviewing {
                ReviewBox(
                    pr: pr,
                    sha: snapshot.head.sha,
                    choices: store.choices,
                    sending: store.sending == "review",
                    review: $store.pending,
                    verdict: $verdict,
                    unread: store.unreadNote,
                    edit: edit,
                    close: { reviewing = false }
                ) {
                    store.sendReview(snapshot, verdict: verdict) { reviewing = false }
                }
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }
        .animation(Motion.quick, value: draft?.id)
        .animation(Motion.quick, value: reviewing)
    }

    func startReview(_ wanted: Verdict) {
        if store.choices.contains(wanted) { verdict = wanted } else { verdict = .comment }
        reviewing = true
    }

    func comment(on target: Target?, editing: PendingNote? = nil) {
        draft = Draft(target: target, code: store.code(for: target), editing: editing)
    }

    func edit(_ note: PendingNote) { comment(on: note.target, editing: note) }

    /// What "Add to review" does. Nil for a comment on the whole PR, which posts right away.
    func addToReview(_ draft: Draft, sha: String) -> ((String) -> Void)? {
        guard let target = draft.target else { return nil }
        return { text in store.keep(text, target, draft.editing, sha: sha) }
    }
}
