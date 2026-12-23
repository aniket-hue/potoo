import Foundation

/// Sends Viewed marks to GitHub one at a time. A mark that fails stays on this Mac and goes out next time.
@MainActor final class ViewedSync {
    private let pr: Pull
    private let key: String
    private let report: (String?) -> Void
    private var unsent: [String: Bool]
    private var busy = false

    init(_ pr: Pull, sha: String, paths: Set<String>, report: @escaping (String?) -> Void) {
        self.pr = pr
        self.report = report
        key = "unsentViews.\(pr.id).\(sha)"
        unsent = (UserDefaults.standard.dictionary(forKey: key) as? [String: Bool] ?? [:]).filter {
            paths.contains($0.key)
        }

        // Marks from before the sync lived only on this Mac, so send them once.
        let old = "viewed.\(pr.id).\(sha)"
        for path in UserDefaults.standard.stringArray(forKey: old) ?? []
        where paths.contains(path) && unsent[path] == nil { unsent[path] = true }
        save()
        UserDefaults.standard.removeObject(forKey: old)
    }

    /// GitHub's marks, with the ones it has not heard about yet on top.
    func merged(_ remote: Set<String>) -> Set<String> {
        var result = remote
        for (path, viewed) in unsent {
            if viewed { result.insert(path) } else { result.remove(path) }
        }

        return result
    }

    func set(_ path: String, _ viewed: Bool) {
        unsent[path] = viewed
        save()
        send()
    }

    func send() {
        guard !busy, !unsent.isEmpty else { return }
        busy = true
        Task {
            defer { busy = false }
            while let (path, viewed) = unsent.first {
                do { try await GitHub.setViewed(pr, path: path, viewed) } catch {
                    report(
                        "Viewed marks are saved here but didn’t reach GitHub. Potoo sends them again when you reopen this PR."
                    )
                    return
                }

                // It may have been toggled again while this one was on its way.
                if unsent[path] == viewed { unsent[path] = nil }
                save()
            }

            report(nil)
        }
    }

    private func save() {
        if unsent.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else {
            UserDefaults.standard.set(unsent, forKey: key)
        }
    }
}

extension GitHub {
    static func viewed(_ pr: Pull) async throws -> Set<String> {
        struct Page: Decodable {
            struct Root: Decodable {
                struct Files: Decodable {
                    struct Info: Decodable {
                        let endCursor: String?
                        let hasNextPage: Bool
                    }

                    struct File: Decodable {
                        let path: String
                        let viewerViewedState: String
                    }

                    let nodes: [File]
                    let pageInfo: Info
                }

                let files: Files?
            }

            let node: Root
        }

        var variables = ["id": pr.node_id]
        var result = Set<String>()
        while true {
            let page: Page = try await graph(
                """
                query($id: ID!, $after: String) {
                  node(id: $id) { ... on PullRequest {
                    files(first: 100, after: $after) { pageInfo { endCursor hasNextPage } nodes { path viewerViewedState } }
                  } }
                }
                """,
                variables
            )
            guard let files = page.node.files else { return result }
            // GitHub clears a mark itself when a push changes that file.
            result.formUnion(files.nodes.filter { $0.viewerViewedState == "VIEWED" }.map(\.path))
            guard files.pageInfo.hasNextPage, let cursor = files.pageInfo.endCursor else { return result }
            variables["after"] = cursor
        }
    }

    static func setViewed(_ pr: Pull, path: String, _ viewed: Bool) async throws {
        struct Done: Decodable {}
        var name = "unmarkFileAsViewed"
        if viewed { name = "markFileAsViewed" }
        let _: Done = try await graph(
            """
            mutation($id: ID!, $path: String!) { \(name)(input: {pullRequestId: $id, path: $path}) { clientMutationId } }
            """,
            ["id": pr.node_id, "path": path]
        )
    }
}
