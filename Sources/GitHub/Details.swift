import Foundation

struct Details: Decodable {
    struct Files: Decodable {
        struct File: Decodable { let path: String }
        let nodes: [File]
    }

    let files: Files?

    struct Requests: Decodable {
        struct Request: Decodable {
            struct Reviewer: Decodable {
                let login: String?
                let slug: String?
            }

            let requestedReviewer: Reviewer?
        }

        let totalCount: Int
        let nodes: [Request]
    }

    struct Commits: Decodable {
        struct Node: Decodable {
            struct Commit: Decodable {
                struct Status: Decodable { let state: String }
                let statusCheckRollup: Status?
            }

            let commit: Commit
        }

        let nodes: [Node]
    }

    let headRefOid: String
    let baseRefOid: String
    let headRefName: String?
    let baseRefName: String?
    /// The branch lives in a fork.
    let isCrossRepository: Bool?
    let additions: Int
    let deletions: Int
    let changedFiles: Int
    let mergeable: String
    let reviewDecision: String?
    let reviewRequests: Requests?
    let commits: Commits
    var ci: String? { commits.nodes.last?.commit.statusCheckRollup?.state }

    var reviewers: [String] {
        (reviewRequests?.nodes ?? []).compactMap { $0.requestedReviewer?.login ?? $0.requestedReviewer?.slug }
    }
}
