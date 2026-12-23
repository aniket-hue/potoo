import SwiftUI

extension ReviewStore {
    func sendReview(_ snapshot: Snapshot, verdict: Verdict, sent: @escaping () -> Void) {
        let review = pending
        send("review") { [self] in
            try await GitHub.review(
                pr,
                sha: snapshot.head.sha,
                verdict: verdict,
                body: review.text,
                notes: review.notes
            )
            pending = PendingReview()
            // The tab may be closed by now, and then nothing else forgets what was sent.
            PendingReview().save(pr)
            LastReview.save(pr, sha: snapshot.head.sha)
            sent()
            if verdict != .comment { approved = verdict == .approve }
            await loadComments()
        }
    }

    func approve(_ snapshot: Snapshot) {
        send("approve") { [self] in
            try await GitHub.review(pr, sha: snapshot.head.sha, verdict: .approve)
            approved = true
        }
    }

    func merge(_ snapshot: Snapshot) {
        send("merge") { [self] in
            try await GitHub.squash(pr, sha: snapshot.head.sha)
            merged = true
        }
    }

    func send(_ name: String, _ action: @escaping () async throws -> Void) {
        guard sending.isEmpty else { return }
        sending = name
        Task {
            do {
                try await action()
                changed()
            } catch { actionError = error.localizedDescription }

            // Read the real state even after an error: a lost reply may still have gone through.
            await loadStanding()
            sending = ""
        }
    }

    func toggleViewed(_ path: String, foldViewed: Bool) {
        guard changes.contains(where: { $0.filename == path }) else { return }
        withAnimation(Motion.quick) {
            if viewed.contains(path) {
                viewed.remove(path)
                collapsed.remove(path)
            } else {
                viewed.insert(path)
                if foldViewed { collapsed.insert(path) }
            }
        }

        sync?.set(path, viewed.contains(path))
    }

    func openStacked(_ item: StackedPull, pulls: [Pull], open: @escaping (Pull) -> Void) {
        guard item.number != pr.number else { return }
        if let known = pulls.first(where: { $0.repo == pr.repo && $0.number == item.number }) { return open(known) }
        Task {
            do { open(try await GitHub.pull(pr.repo, item.number)) } catch {
                commentError = "Couldn’t open #\(item.number). \(error.localizedDescription)"
            }
        }
    }
}
