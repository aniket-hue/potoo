import Foundation

extension GitHub {
    /// One request for the summary, the verdict and every comment, so GitHub takes all of it or none.
    static func review(_ pr: Pull, sha: String, verdict: Verdict, body: String = "", notes: [PendingNote] = [])
        async throws
    {
        struct Review: Decodable { let state: String }
        let live = try await snapshot(pr)
        guard live.state == "open", live.head.sha == sha else {
            throw ReviewError("PR changed. Refresh before sending your review.")
        }

        var payload: [String: Any] = ["event": verdict.rawValue, "commit_id": sha]
        if !body.isEmpty { payload["body"] = body }
        if !notes.isEmpty {
            payload["comments"] = notes.map { note in
                var item: [String: Any] = [
                    "path": note.target.path, "line": note.target.line, "side": note.target.side, "body": note.body,
                ]
                if let start = note.target.start {
                    item["start_line"] = start
                    item["start_side"] = note.target.side
                }

                return item
            }
        }

        let review: Review
        do { review = try await submit(pr.endpoint + "/reviews", payload) } catch {
            // A 4xx is a clear no. Anything else may have gone through.
            if error.localizedDescription.hasPrefix("GitHub 4") { throw error }
            throw ReviewError(
                "Review unconfirmed. Check GitHub before sending it again.\n\(error.localizedDescription)"
            )
        }

        guard review.state == verdict.state else {
            throw ReviewError("GitHub saved the review as \(review.state.lowercased()). Check it there.")
        }
    }

    /// Finished reviews that say something: a verdict or a summary. Their inline comments load separately.
    static func reviews(_ pr: Pull) async throws -> [Note] {
        struct Review: Decodable {
            let id: Int
            let node_id: String
            let user: Note.User?
            let body: String?
            let state: String
            let submitted_at: Date?
            let commit_id: String?
        }

        let all: [Review] = try await pages(pr.endpoint + "/reviews")
        return all.compactMap { review in
            let body = review.body ?? ""
            guard let date = review.submitted_at, review.state != "COMMENTED" || !body.isEmpty else { return nil }
            return Note(
                id: review.id,
                node_id: review.node_id,
                in_reply_to_id: nil,
                created_at: date,
                user: review.user,
                body: body,
                path: nil,
                line: nil,
                side: nil,
                start_line: nil,
                start_side: nil,
                original_start_line: nil,
                original_line: nil,
                diff_hunk: nil,
                verdict: review.state,
                commit: review.commit_id
            )
        }
    }
}
