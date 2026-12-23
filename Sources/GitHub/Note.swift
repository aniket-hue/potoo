import Foundation

struct Note: Decodable, Identifiable {
    struct User: Decodable { let login: String }
    let id: Int
    let node_id: String
    let in_reply_to_id: Int?
    let created_at: Date
    let user: User?
    let body: String
    let path: String?
    let line: Int?
    let side: String?
    let start_line: Int?
    let start_side: String?
    let original_start_line: Int?
    let original_line: Int?
    let diff_hunk: String?
    /// Set only on a whole review, never sent by GitHub for a comment.
    var verdict: String?
    /// The commit a whole review was about.
    var commit: String?

    var lineLabel: String? {
        guard let end = line ?? original_line else { return nil }
        var start = start_line
        if line == nil { start = original_start_line }
        if let start, start < end { return "lines \(start)–\(end)" }
        return "line \(end)"
    }
}
