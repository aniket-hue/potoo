import Foundation

struct Condition: Identifiable, Codable, Equatable {
    let id: String
    var value: String
    var spec: Spec { Self.specs.first { $0.id == id }! }
    typealias Option = (label: String, value: String)

    struct Spec: Identifiable {
        let id: String
        let title: String
        let section: String
        var options: [Option]
        var custom: String?
        var local: Bool { ["size", "files", "path", "unseen", "conflicts", "none"].contains(id) }

        init(_ section: String, _ id: String, _ title: String, _ options: [Option], _ custom: String? = nil) {
            self.section = section
            self.id = id
            self.title = title
            self.options = options
            self.custom = custom
        }
    }

    static let specs: [Spec] = [
        Spec("People", "author", "Author", [("me", "author:@me"), ("not me", "-author:@me")], "GitHub login"),
        Spec("People", "review-requested", "Reviewer requested", [("me", "review-requested:@me")], "Login or org/team"),
        Spec("People", "none", "No reviewer assigned", [("yes", "nobody is requested to review")]),
        Spec(
            "People",
            "reviewed-by",
            "Reviewed by",
            [("not me yet", "-reviewed-by:@me"), ("me", "reviewed-by:@me")],
            "GitHub login"
        ),
        Spec("People", "assignee", "Assignee", [("me", "assignee:@me"), ("nobody", "no:assignee")], "GitHub login"),
        Spec("People", "mentions", "Mentions", [("me", "mentions:@me")], "GitHub login"),
        Spec(
            "Status",
            "status",
            "CI checks",
            [("passing", "status:success"), ("failing", "status:failure"), ("running", "status:pending")]
        ),
        Spec(
            "Status",
            "review",
            "Review state",
            [
                ("not reviewed", "review:none"), ("approved", "review:approved"),
                ("changes requested", "review:changes_requested"),
            ]
        ),
        Spec("Status", "draft", "Drafts", [("hidden", "draft:false"), ("only", "draft:true")]),
        Spec(
            "Status",
            "conflicts",
            "Merge conflicts",
            [("none", "no merge conflicts"), ("has conflicts", "has merge conflicts")]
        ),
        Spec(
            "Status",
            "label",
            "Label",
            [("not wip", "-label:wip"), ("needs-review", "label:needs-review")],
            "Label name"
        ),
        Spec("Status", "linked", "Linked issue", [("yes", "linked:issue"), ("no", "-linked:issue")]),
        Spec("Code", "repo", "Repository", [], "owner/repository"),
        Spec("Code", "base", "Base branch", [("main", "base:main")], "Branch name"),
        Spec(
            "Code",
            "size",
            "Size",
            [
                ("under 500 lines", "fewer than 500 lines changed"),
                ("under 100 lines", "fewer than 100 lines changed"), ("500+ lines", "500 or more lines changed"),
            ]
        ),
        Spec(
            "Code",
            "files",
            "Files changed",
            [("under 10", "fewer than 10 files changed"), ("30+", "30 or more files changed")]
        ),
        Spec("Code", "path", "Touches path", [], "Sources/"),
        Spec("Time", "updated", "Updated", [("last 3 days", "recent"), ("older than a week", "older")]),
        Spec("Time", "created", "Opened", [("last 7 days", "recent"), ("over a month ago", "older")]),
        Spec("Time", "comments", "Comments", [("none", "comments:0"), ("5 or more", "comments:>=5")]),
        Spec("Time", "unseen", "New commits since I looked", [("yes", "new commits since you last opened it")]),
    ]

    var choice: Int? { spec.options.firstIndex { $0.value == value } }
    var label: String { spec.options.first { $0.value == value }?.label ?? value }

    var clause: String {
        if id == "path" { return "changes a file matching \(value)" }
        if id == "updated" || id == "created" {
            let date = Calendar.current.date(byAdding: .day, value: -limitInDays, to: Date()) ?? Date()
            let day = date.ISO8601Format(.iso8601.year().month().day())
            if value == "recent" { return "\(id):>=\(day)" }
            return "\(id):<\(day)"
        }

        if choice != nil { return value }
        if id == "review-requested" && value.contains("/") { return "team-review-requested:\(value)" }
        return "\(id):\"\(value.replacingOccurrences(of: "\"", with: ""))\""
    }

    /// How far back the Updated and Opened choices look.
    private var limitInDays: Int {
        if id == "updated" {
            if value == "recent" { return 3 }
            return 7
        }

        if value == "recent" { return 7 }
        return 30
    }

    func matches(_ pr: Pull) -> Bool {
        guard let meta = pr.details else { return false }
        switch id {
        case "none": return meta.reviewRequests?.totalCount == 0
        case "conflicts":
            if choice == 0 { return meta.mergeable == "MERGEABLE" }
            return meta.mergeable == "CONFLICTING"
        case "size":
            let count = meta.additions + meta.deletions
            if choice == 1 { return count < 100 }
            if choice == 2 { return count >= 500 }
            return count < 500
        case "files":
            if choice == 0 { return meta.changedFiles < 10 }
            return meta.changedFiles >= 30
        case "path": return pr.paths?.contains { $0.localizedCaseInsensitiveContains(value) } == true
        case "unseen":
            guard let seen = UserDefaults.standard.string(forKey: "seen." + pr.id) else { return false }
            return seen != meta.headRefOid
        default: return true
        }
    }
}
