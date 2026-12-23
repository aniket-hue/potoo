import SwiftUI

extension ReviewStore {
    /// Loads the files and opens on the right page. On failure `snapshot` stays nil and `error` says why.
    func loadChanges(start: String, foldViewed: Bool, foldGenerated: Bool) async {
        do {
            // Runs beside the files, so a synced file is already folded when the diff appears.
            async let marks = try? GitHub.viewed(pr)
            let (version, files) = try await loadFiles()
            let remote = await marks
            try Task.checkCancellation()
            tree = ChangeTree(files)
            changes = tree.changes
            let left = UserDefaults.standard.string(forKey: "left." + pr.id)
            let paths = Set(files.map(\.filename))
            let sync = ViewedSync(pr, sha: version.head.sha, paths: paths) { [weak self] in self?.viewedError = $0 }
            self.sync = sync
            viewed = sync.merged(remote ?? []).intersection(paths)
            resume(at: left)
            section = start
            let nothingToRead = selected == nil
            if nothingToRead && start == "Files" { section = "Description" }
            pending = PendingReview.load(pr)
            let kept = SavedReplies.load(pr)
            drafts = kept.replies
            typed = kept.comment
            snapshot = version
            error = nil
            UserDefaults.standard.set(version.head.sha, forKey: "seen." + pr.id)
            if remote == nil { viewedError = "GitHub didn’t send your viewed marks. Refresh to retry." }
            sync.send()
            if foldViewed { collapsed = viewed }
            if foldGenerated { collapsed.formUnion(files.filter(isGenerated).map(\.filename)) }
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    /// Opens on the file the last visit ended at, or on the next unread one when that is done.
    func resume(at left: String?) {
        let names = changes.map(\.filename)
        selected = names.first
        guard let left, let index = names.firstIndex(of: left),
            let next = (names[index...] + names[..<index]).first(where: { !viewed.contains($0) }), next != names.first
        else { return }
        resumed = next
    }

    /// The files, with a snapshot that matches them.
    func loadFiles() async throws -> (Snapshot, [Change]) {
        // Only reuse a patch after a live check of both sides of the comparison.
        var confirmed: Snapshot?
        var before: (base: String, head: String)
        if let detail = pr.details {
            before = (detail.baseRefOid, detail.headRefOid)
        } else {
            let live = try await GitHub.snapshot(pr)
            before = (live.base.sha, live.head.sha)
            confirmed = live
        }

        for _ in 0..<2 {
            try Task.checkCancellation()
            let key = "\(pr.id):\(before.base):\(before.head)" as NSString
            let hit = cache.patches.object(forKey: key)
            if let hit, let confirmed { return (confirmed, hit.files) }
            let files: [Change]
            if let hit {
                files = hit.files
            } else {
                files = try await GitHub.pages(pr.endpoint + "/files")
            }

            let end = try await GitHub.snapshot(pr)
            try Task.checkCancellation()
            if before.base == end.base.sha && before.head == end.head.sha {
                if hit == nil {
                    var cost = 0
                    for file in files { cost += 256 + (file.patch?.utf8.count ?? 0) }
                    cache.patches.setObject(ReadCache.Patch(files), forKey: key, cost: cost)
                }

                return (end, files)
            }

            confirmed = end
            before = (end.base.sha, end.head.sha)
        }

        throw ReviewError("The pull request changed while loading. Refresh to see the latest diff.")
    }

    /// Loads comments, reviews and thread states.
    func loadComments() async {
        commentError = nil
        async let inline: [Note] = GitHub.pages(pr.endpoint + "/comments")
        async let general: [Note] = GitHub.pages("repos/\(pr.repo)/issues/\(pr.number)/comments")
        async let status = GitHub.threads(pr)
        async let finished = GitHub.reviews(pr)
        do {
            let existing = try await inline
            try Task.checkCancellation()
            let ids = Set(existing.map(\.id))
            var indexed = CommentIndex()
            for note in existing { indexed.append(note) }
            for note in notes.all where !ids.contains(note.id) { indexed.append(note) }
            notes = indexed
        } catch {
            if Task.isCancelled { return }
            commentError = "Inline comments couldn’t load. Refresh to retry."
        }

        do {
            let existing = try await general
            try Task.checkCancellation()
            let ids = Set(existing.map(\.id))
            discussion = existing + discussion.filter { !ids.contains($0.id) }
        } catch {
            if Task.isCancelled { return }
            commentError = "PR comments couldn’t load. Refresh to retry."
        }

        do { reviews = try await finished } catch {
            if !Task.isCancelled { commentError = "Reviews couldn’t load. Refresh to retry." }
        }

        do { threads = try await status } catch {
            if !notes.all.isEmpty { commentError = "Thread status is unavailable. Refresh to retry." }
        }

        if !Task.isCancelled { loadedComments = true }
    }

    /// Loads what changed after your last review, at commit `sha`.
    func loadFresh(_ snapshot: Snapshot, after sha: String) async {
        do {
            let before = try await GitHub.changes(pr, base: snapshot.base.sha, at: sha)
            let now = changes
            fresh = await Task.detached { SinceReview.changes(now, before: before) }.value
        } catch {
            since = false
            commentError = "Couldn’t compare with your last review. \(error.localizedDescription)"
        }
    }
}
