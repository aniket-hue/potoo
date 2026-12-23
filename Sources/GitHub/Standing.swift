import Foundation

/// What the signed-in person may do with a PR right now.
struct Standing: Decodable {
    struct Review: Decodable {
        struct Commit: Decodable { let oid: String }
        let state: String
        let commit: Commit?
    }

    struct Repo: Decodable {
        let squashMergeAllowed: Bool
        let viewerPermission: String?
    }

    let state: String
    let isDraft: Bool
    let headRefOid: String
    let viewerDidAuthor: Bool
    let isMergeQueueEnabled: Bool
    let mergeStateStatus: String
    let reviewDecision: String?
    let viewerLatestReview: Review?
    let repository: Repo

    var isOpen: Bool { state == "OPEN" }
    var canMerge: Bool { ["WRITE", "MAINTAIN", "ADMIN"].contains(repository.viewerPermission ?? "") }
    /// An approval of an older commit does not count, so the button comes back after a push.
    var approved: Bool { viewerLatestReview?.state == "APPROVED" && viewerLatestReview?.commit?.oid == headRefOid }

    /// Why merging is off, or nil when GitHub would accept it.
    var mergeBlock: String? {
        if isDraft { return "This PR is still a draft" }
        if !repository.squashMergeAllowed { return "This repository does not allow squash merges" }
        if isMergeQueueEnabled { return "This branch uses a merge queue. Merge it on GitHub" }
        switch mergeStateStatus {
        case "CLEAN", "UNSTABLE", "HAS_HOOKS": return nil
        case "DIRTY": return "Resolve the conflicts first"
        case "BEHIND": return "Update the branch first"
        case "UNKNOWN": return "GitHub is still checking for conflicts. Refresh in a moment"
        default:
            if reviewDecision == "REVIEW_REQUIRED" { return "Needs an approval first" }
            if reviewDecision == "CHANGES_REQUESTED" { return "A reviewer asked for changes" }
            return "Blocked by a required check or branch rule"
        }
    }
}
