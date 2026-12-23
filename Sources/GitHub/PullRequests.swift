import Foundation

extension GitHub {
    struct Results: Decodable {
        let items: [Pull]
        let total_count: Int
    }

    static func inbox(_ query: String, sort: Order, page: Int, limit: Int = 50) async throws -> Results {
        var direction = "desc"
        if sort == .oldest { direction = "asc" }
        var parts = URLComponents(string: "search/issues")!
        parts.queryItems = [
            URLQueryItem(name: "q", value: "is:pr \(query)"), URLQueryItem(name: "sort", value: sort.field),
            URLQueryItem(name: "order", value: direction), URLQueryItem(name: "per_page", value: String(limit)),
            URLQueryItem(name: "page", value: "\(page)"),
        ]
        // URLComponents leaves "+" alone, but GitHub reads it as a space.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return try await run(parts.string!)
    }

    static func snapshot(_ pr: Pull) async throws -> Snapshot {
        try await run(pr.endpoint)
    }

    static func details(_ pulls: [Pull], includeFiles: Bool) async throws -> [String: Details] {
        struct Batch: Decodable { let nodes: [Details?] }
        let result: Batch = try await graph(
            """
            query($ids: [ID!]!, $paths: Boolean!) {
              nodes(ids: $ids) {
                ... on PullRequest {
                  headRefOid baseRefOid headRefName baseRefName isCrossRepository additions deletions changedFiles mergeable reviewDecision
                  files(first: 100) @include(if: $paths) { nodes { path } }
                  reviewRequests(first: 100) {
                    totalCount nodes { requestedReviewer { ... on User { login } ... on Team { slug } } }
                  }
                  commits(last: 1) { nodes { commit { statusCheckRollup { state } } } }
                }
              }
            }
            """,
            ["ids": pulls.map(\.node_id), "paths": includeFiles]
        )
        var values: [String: Details] = [:]
        for (pr, value) in zip(pulls, result.nodes) { values[pr.id] = value }
        return values
    }

    static func standing(_ pr: Pull) async throws -> Standing {
        struct Root: Decodable { let node: Standing }
        var result: Standing
        var tries = 0
        repeat {
            // GitHub works out conflicts only when asked, so the first answer is often UNKNOWN.
            if tries > 0 { try await Task.sleep(for: .seconds(2)) }
            let root: Root = try await graph(
                """
                query($id: ID!) {
                  node(id: $id) { ... on PullRequest {
                    state isDraft headRefOid viewerDidAuthor isMergeQueueEnabled mergeStateStatus reviewDecision
                    viewerLatestReview { state commit { oid } }
                    repository { squashMergeAllowed viewerPermission }
                  } }
                }
                """,
                ["id": pr.node_id]
            )
            result = root.node
            tries += 1
        } while result.isOpen && result.mergeStateStatus == "UNKNOWN" && tries < 3
        return result
    }

    /// GitHub refuses the merge if the head is no longer `sha`, so unread commits never go in.
    static func squash(_ pr: Pull, sha: String) async throws {
        struct Merge: Decodable {
            let merged: Bool
            let message: String
        }

        let result: Merge = try await submit(
            pr.endpoint + "/merge",
            ["merge_method": "squash", "sha": sha],
            method: "PUT"
        )
        guard result.merged else { throw ReviewError(result.message) }
    }
}
