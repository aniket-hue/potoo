import SwiftUI

/// One PR's data and what a review can do with it.
/// SwiftUI may build spare copies of a view, so creating a store must not start any work.
@MainActor @Observable final class ReviewStore {
    let pr: Pull
    let cache: ReadCache
    /// Called after an approval or merge, so the inbox reloads its rows.
    let changed: () -> Void

    var snapshot: Snapshot?
    var changes: [Change] = []
    var tree = ChangeTree([])
    var error: String?
    /// GitHub has newer commits than this screen.
    var outdated = false
    var stack: [StackedPull] = []

    /// Shows only what changed after your last review.
    var since = false
    var fresh: [Change]?

    /// The page on screen.
    var section = "Files"
    var selected: String?
    /// Where the last visit ended, when that was not the first file.
    var resumed: String?

    var viewed = Set<String>()
    /// Files folded down to their header. Marking a file viewed folds it.
    var collapsed = Set<String>()
    var sync: ViewedSync?
    var viewedError: String?

    var notes = CommentIndex()
    var discussion: [Note] = []
    var threads: [String: Thread] = [:]
    /// Finished reviews with a verdict or a summary.
    var reviews: [Note] = []
    var commentError: String?
    var loadedComments = false

    var pending = PendingReview()
    /// Reply text by the first comment of its thread.
    var drafts: [Int: String] = [:]
    /// The text of the open comment panel, kept so a refresh can bring it back.
    var typed: SavedReplies.Comment?

    var checks: [PullCheck]?
    var checksError: String?
    var checksRefresh = 0

    var standing: Standing?
    /// The action on its way to GitHub, or empty.
    var sending = ""
    var approved = false
    var merged = false
    var actionError = ""

    init(pr: Pull, cache: ReadCache, changed: @escaping () -> Void) {
        self.pr = pr
        self.cache = cache
        self.changed = changed
    }

    var saved: SavedReplies { SavedReplies(replies: drafts, comment: typed) }

    /// The changes on screen: all of them, or only the ones after your last review.
    var shown: [Change] {
        if since { return fresh ?? [] }
        return changes
    }

    /// The changes that match the sidebar search.
    func shown(matching filter: String) -> [Change] {
        if filter.isEmpty { return shown }
        return shown.filter { $0.filename.localizedCaseInsensitiveContains(filter) }
    }

    var conversationCount: Int { discussion.count + notes.all.count + reviews.count }

    /// Files without a viewed mark. Empty for someone who does not use the marks, so the reminder never turns into noise.
    var unread: [String] {
        if viewed.isEmpty { return [] }
        return changes.filter { !viewed.contains($0.filename) && !isGenerated($0) }.map(\.filename)
    }

    var unreadNote: String {
        guard let first = unread.first else { return "" }
        let name = (first as NSString).lastPathComponent
        if unread.count == 1 { return "\(name) is not marked viewed yet." }
        return "\(unread.count) files are not marked viewed yet, starting with \(name)."
    }

    /// GitHub refuses a verdict on your own PR, and Potoo doesn't approve drafts.
    var choices: [Verdict] {
        guard let standing, !standing.viewerDidAuthor else { return [.comment] }
        if standing.isDraft { return [.comment, .changes] }
        return [.comment, .approve, .changes]
    }

    func mergeSummary(_ snapshot: Snapshot) -> String {
        var become = "commits become"
        if snapshot.commits == 1 { become = "commit becomes" }
        var text = "\(snapshot.commits) \(become) one, at \(snapshot.head.sha.prefix(7))."
        if standing?.mergeStateStatus == "UNSTABLE" { text += " Some optional checks are failing or still running." }
        return text
    }

    /// Rebuilds the sidebar for the changes on screen.
    func arrange(matching filter: String) {
        tree = ChangeTree(shown(matching: filter))
        if !shown.contains(where: { $0.filename == selected }) { selected = shown.first?.filename ?? selected }
    }
}
