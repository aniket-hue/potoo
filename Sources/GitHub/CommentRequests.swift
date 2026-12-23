import Foundation

extension GitHub {
    static func post(_ pr: Pull, commit: String, body: String, target: Target?) async throws -> Note {
        let current = try await snapshot(pr)
        guard current.state == "open", current.head.sha == commit else {
            throw ReviewError("The PR changed. Copy your draft and refresh before commenting.")
        }

        var payload: [String: Any] = ["body": body]
        var endpoint = "repos/\(pr.repo)/issues/\(pr.number)/comments"
        if let target {
            endpoint = pr.endpoint + "/comments"
            payload["commit_id"] = commit
            payload["path"] = target.path
            payload["line"] = target.line
            payload["side"] = target.side
            if let start = target.start {
                payload["start_line"] = start
                payload["start_side"] = target.side
            }
        }

        do {
            return try await submit(endpoint, payload)
        } catch {
            throw ReviewError(
                "Post unconfirmed. Check GitHub before retrying to avoid a duplicate.\n\(error.localizedDescription)"
            )
        }
    }

    static func reply(_ pr: Pull, root: Note, sha: String, body: String) async throws -> Note {
        let live = try await snapshot(pr)
        guard live.state == "open", live.head.sha == sha else {
            throw ReviewError("PR changed. Refresh before replying.")
        }

        return try await submit(pr.endpoint + "/comments/\(root.id)/replies", ["body": body])
    }

    static func threads(_ pr: Pull) async throws -> [String: Thread] {
        struct Page: Decodable {
            struct Root: Decodable {
                struct Connection: Decodable {
                    struct Info: Decodable {
                        let endCursor: String?
                        let hasNextPage: Bool
                    }

                    let nodes: [Thread]
                    let pageInfo: Info
                }

                let reviewThreads: Connection
            }

            let node: Root
        }

        var variables = ["id": pr.node_id]
        var result: [String: Thread] = [:]
        while true {
            let page: Page = try await graph(
                """
                query($id: ID!, $after: String) {
                  node(id: $id) { ... on PullRequest {
                    reviewThreads(first: 100, after: $after) {
                      pageInfo { endCursor hasNextPage }
                      nodes { id isResolved viewerCanResolve comments(first: 1) { nodes { id } } }
                    }
                  } }
                }
                """,
                variables
            )
            let connection = page.node.reviewThreads
            for thread in connection.nodes {
                if let key = thread.comments.nodes.first?.id { result[key] = thread }
            }

            guard connection.pageInfo.hasNextPage, let cursor = connection.pageInfo.endCursor else { break }
            variables["after"] = cursor
        }

        return result
    }

    static func resolve(_ pr: Pull, root: Note) async throws {
        struct Result: Decodable {
            struct Payload: Decodable {
                struct Status: Decodable { let isResolved: Bool }
                let thread: Status
            }

            let resolveReviewThread: Payload
        }

        guard let thread = try await threads(pr)[root.node_id], !thread.isResolved, thread.viewerCanResolve else {
            throw ReviewError("This thread changed or cannot be resolved. Refresh the review.")
        }

        let result: Result = try await graph(
            """
            mutation($id: ID!) {
              resolveReviewThread(input: {threadId: $id}) { thread { isResolved } }
            }
            """,
            ["id": thread.id]
        )
        if !result.resolveReviewThread.thread.isResolved { throw ReviewError("Resolve was not confirmed.") }
    }
}
