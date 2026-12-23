import Foundation

/// Replies and the open comment panel of one PR. Saved on every change, like the waiting comments.
struct SavedReplies: Codable, Equatable {
    struct Comment: Codable, Equatable {
        /// Nil for a comment on the whole PR.
        var target: Target?
        /// The commit it was written on.
        var sha: String
        var text: String
    }

    /// Reply text by the first comment of its thread.
    var replies: [Int: String] = [:]
    var comment: Comment?

    var count: Int {
        var total = replies.values.count { !Self.blank($0) }
        if let comment, !Self.blank(comment.text) { total += 1 }
        return total
    }

    private static func blank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private static func key(_ pr: Pull) -> String { "replies." + pr.id }

    static func load(_ pr: Pull) -> SavedReplies {
        guard let data = UserDefaults.standard.data(forKey: key(pr)) else { return SavedReplies() }
        return (try? JSONDecoder().decode(SavedReplies.self, from: data)) ?? SavedReplies()
    }

    func save(_ pr: Pull) {
        if count == 0 {
            UserDefaults.standard.removeObject(forKey: Self.key(pr))
        } else if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key(pr))
        }
    }

    /// Forgets what was just sent, even if its tab was closed meanwhile. Otherwise it would come back and could be sent twice.
    static func sent(_ pr: Pull, _ change: (inout SavedReplies) -> Void) {
        var saved = load(pr)
        change(&saved)
        saved.save(pr)
    }
}
