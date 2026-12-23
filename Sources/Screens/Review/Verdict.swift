enum Verdict: String {
    case comment = "COMMENT", approve = "APPROVE", changes = "REQUEST_CHANGES"

    var label: String {
        switch self {
        case .comment: return "Comment"
        case .approve: return "Approve"
        case .changes: return "Request changes"
        }
    }

    /// What GitHub answers when it accepted the review.
    var state: String {
        switch self {
        case .comment: return "COMMENTED"
        case .approve: return "APPROVED"
        case .changes: return "CHANGES_REQUESTED"
        }
    }
}
