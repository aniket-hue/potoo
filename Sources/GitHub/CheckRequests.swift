import Foundation

extension GitHub {
    static func checks(_ pr: Pull) async throws -> [PullCheck] {
        struct Context: Decodable {
            struct Suite: Decodable {
                struct Run: Decodable {
                    struct Workflow: Decodable { let name: String }
                    let databaseId: Int?
                    let workflow: Workflow
                }

                let workflowRun: Run?
            }

            // A check run.
            let id: String
            let databaseId: Int?
            let name: String?
            let status: String?
            let conclusion: String?
            let title: String?
            let startedAt: Date?
            let completedAt: Date?
            let detailsUrl: String?
            let checkSuite: Suite?
            // An older commit status.
            let context: String?
            let state: String?
            let description: String?
            let targetUrl: String?
            let isRequired: Bool
        }

        struct Page: Decodable {
            struct Root: Decodable {
                struct Commits: Decodable {
                    struct Node: Decodable {
                        struct Commit: Decodable {
                            struct Rollup: Decodable {
                                struct Contexts: Decodable {
                                    struct Info: Decodable {
                                        let endCursor: String?
                                        let hasNextPage: Bool
                                    }

                                    let nodes: [Context?]
                                    let pageInfo: Info
                                }

                                let contexts: Contexts
                            }

                            let statusCheckRollup: Rollup?
                        }

                        let commit: Commit
                    }

                    let nodes: [Node]
                }

                let commits: Commits
            }

            let node: Root
        }

        var variables = ["id": pr.node_id]
        var found: [Context] = []
        while true {
            let page: Page = try await graph(
                """
                query($id: ID!, $after: String) {
                  node(id: $id) { ... on PullRequest {
                    commits(last: 1) { nodes { commit { statusCheckRollup { contexts(first: 100, after: $after) {
                      pageInfo { endCursor hasNextPage }
                      nodes {
                        ... on CheckRun {
                          id databaseId name status conclusion title startedAt completedAt detailsUrl isRequired(pullRequestId: $id)
                          checkSuite { workflowRun { databaseId workflow { name } } }
                        }
                        ... on StatusContext { id context state description targetUrl isRequired(pullRequestId: $id) }
                      }
                    } } } } }
                  } }
                }
                """,
                variables
            )
            guard let contexts = page.node.commits.nodes.last?.commit.statusCheckRollup?.contexts else { break }
            found += contexts.nodes.compactMap { $0 }
            guard contexts.pageInfo.hasNextPage, let cursor = contexts.pageInfo.endCursor else { break }
            variables["after"] = cursor
        }

        let checks = found.map { item in
            let run = item.checkSuite?.workflowRun
            var parts = [run?.workflow.name, item.title ?? item.description].compactMap { $0 }.filter { !$0.isEmpty }
            if let start = item.startedAt, let end = item.completedAt, end > start {
                parts.append(
                    Duration.seconds(end.timeIntervalSince(start)).formatted(
                        .units(allowed: [.hours, .minutes, .seconds], width: .narrow)
                    )
                )
            }

            // A run has no conclusion until it finishes.
            var result = item.conclusion
            if item.context != nil { result = item.state }
            let state: PullCheck.State
            switch result ?? "PENDING" {
            case "SUCCESS": state = .passed
            case "NEUTRAL", "SKIPPED": state = .skipped
            case "PENDING", "EXPECTED": state = .running
            default: state = .failed
            }

            var job: Int?
            if run != nil { job = item.databaseId }
            return PullCheck(
                id: item.id,
                name: item.name ?? item.context ?? "Check",
                detail: parts.joined(separator: "  ·  "),
                state: state,
                required: item.isRequired,
                url: (item.detailsUrl ?? item.targetUrl).flatMap(URL.init),
                job: job,
                run: run?.databaseId
            )
        }

        return checks.sorted { ($0.state.rawValue, $0.name) < ($1.state.rawValue, $1.name) }
    }

    static func log(_ pr: Pull, job: Int) async throws -> Data {
        try await send(URL(string: "https://api.github.com/repos/\(pr.repo)/actions/jobs/\(job)/logs")!).0
    }

    static func rerun(_ pr: Pull, job: Int) async throws {
        _ = try await send(
            URL(string: "https://api.github.com/repos/\(pr.repo)/actions/jobs/\(job)/rerun")!,
            method: "POST"
        )
    }

    static func rerunFailed(_ pr: Pull, run: Int) async throws {
        _ = try await send(
            URL(string: "https://api.github.com/repos/\(pr.repo)/actions/runs/\(run)/rerun-failed-jobs")!,
            method: "POST"
        )
    }
}
