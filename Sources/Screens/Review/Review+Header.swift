import SwiftUI

extension Review {
    /// What this review puts in the window header.
    func header(_ snapshot: Snapshot) -> HeaderAccessory {
        HeaderAccessory(
            key:
                "\(instance)-\(snapshot.state)-\(store.sending)-\(store.approved)-\(store.merged)-\(store.standing?.state ?? "")-\(store.standing?.mergeBlock ?? "")-\(store.pending.notes.count)-\(store.pending.isEmpty)",
            center: AnyView(
                SearchButton(prompt: "Jump to file, PR or command") { palette = true }
            ),
            trailing: AnyView(
                HStack(spacing: Space.s) {
                    Button(reviewTitle) { startReview(.comment) }
                        .buttonStyle(StudioButton())
                        .disabled(snapshot.state != "open")
                        .help("Write a summary and send your waiting comments")
                    decisions(snapshot)
                }
                .fixedSize()
                .padding(.trailing, Space.xs)
            )
        )
    }

    /// Approve and merge, as far as this person and this PR allow.
    @ViewBuilder func decisions(_ snapshot: Snapshot) -> some View {
        if let standing = store.standing {
            let done = store.approved || standing.approved
            let isMerged = store.merged || standing.state == "MERGED"
            if isMerged {
                Tag("Merged", .mint)
            } else if !standing.isOpen {
                Tag("Closed")
            } else {
                // GitHub does not let you approve your own PR.
                if !standing.viewerDidAuthor {
                    Button(approveTitle(done: done)) {
                        // Waiting comments belong in the same review as the approval.
                        if !store.pending.isEmpty {
                            startReview(.approve)
                        } else if confirmApprove {
                            confirming = true
                        } else {
                            store.approve(snapshot)
                        }
                    }
                    .buttonStyle(StudioButton(primary: !done))
                    .disabled(!store.sending.isEmpty || done || standing.isDraft)
                }

                if standing.canMerge {
                    Button(mergeTitle) { confirmingMerge = true }
                        .buttonStyle(StudioButton(primary: done || standing.viewerDidAuthor))
                        .disabled(!store.sending.isEmpty || standing.mergeBlock != nil)
                        .help(standing.mergeBlock ?? "Squash all commits into one and merge")
                }
            }
        }
    }

    func approveTitle(done: Bool) -> String {
        if done { return "Approved" }
        return "Approve"
    }

    var reviewTitle: String {
        if store.pending.notes.isEmpty { return "Review" }
        return "Review · \(store.pending.notes.count)"
    }

    var mergeTitle: String {
        if store.sending == "merge" { return "Merging…" }
        return "Squash and merge"
    }
}
