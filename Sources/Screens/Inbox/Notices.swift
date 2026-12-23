import SwiftUI

/// One unread GitHub notification.
struct GitHubNotice: Decodable, Identifiable {
    struct Subject: Decodable {
        let title: String
        let url: URL?
        let type: String
    }

    struct Repo: Decodable {
        let full_name: String
        let html_url: URL
    }

    let id: String
    let reason: String
    let updated_at: Date
    let subject: Subject
    let repository: Repo

    var number: Int? {
        guard let url = subject.url else { return nil }
        return Int(url.lastPathComponent)
    }

    var isPull: Bool { subject.type == "PullRequest" && number != nil }

    /// The page to open for things Potoo doesn't show, such as issues.
    var page: URL {
        if subject.type == "Issue", let number { return repository.html_url.appending(path: "issues/\(number)") }
        return repository.html_url
    }

    /// Where in the PR to land.
    var section: String {
        if reason == "review_requested" || reason == "assign" { return "Files" }
        return "Conversation"
    }

    var label: (text: String, tint: Color) {
        switch reason {
        case "mention": return ("Mentioned you", .link)
        case "team_mention": return ("Mentioned your team", .link)
        case "review_requested": return ("Review requested", .amber)
        case "assign": return ("Assigned to you", .amber)
        case "author": return ("Your PR or issue", .mint)
        case "comment": return ("You commented", .muted)
        case "ci_activity": return ("CI", .muted)
        case "state_change": return ("Closed or merged", .muted)
        default: return ("Subscribed", .muted)
        }
    }
}

extension GitHub {
    // GitHub gives at most 50 unread ones per page, and more than that is easier to clear on github.com.
    static func notices() async throws -> [GitHubNotice] { try await run("notifications?per_page=50") }

    static func markRead(_ notice: GitHubNotice) async throws {
        _ = try await send(URL(string: "https://api.github.com/notifications/threads/\(notice.id)")!, method: "PATCH")
    }

    /// The issues endpoint answers in the same shape as search, which is what the inbox opens.
    static func pull(_ repo: String, _ number: Int) async throws -> Pull {
        try await run("repos/\(repo)/issues/\(number)")
    }
}

struct NoticeList: View {
    let notices: [GitHubNotice]?
    let error: String?
    /// The one being opened.
    let opening: String?
    let open: (GitHubNotice) -> Void
    let markRead: (GitHubNotice) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                Text("Notifications")
                    .font(.pageHeading)
                    .foregroundStyle(Color.text)
                if let notices { Text(countText(notices)).font(.numeric).foregroundStyle(Color.muted) }
                Spacer()
            }
            .padding(.horizontal, Space.l)
            .frame(height: 56)
            .edge(.bottom)
            if let error, notices != nil { Notice(error, .coral).padding(.horizontal, Space.s).edge(.bottom, .rowLine) }
            if let notices {
                if notices.isEmpty {
                    EmptyState(
                        symbol: "notifications",
                        title: "All read",
                        detail: "New mentions, replies and review requests show up here."
                    )
                } else {
                    ThinScroll {
                        LazyVStack(spacing: 0) {
                            ForEach(notices) {
                                NoticeRow(notice: $0, opening: opening == $0.id, open: open, markRead: markRead)
                            }
                        }
                    }
                }
            } else if let error {
                EmptyState(symbol: "cancel", title: "Couldn’t load notifications", detail: explanation(error))
            } else {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func countText(_ notices: [GitHubNotice]) -> String {
        if notices.count == 50 { return "50+" }
        return "\(notices.count)"
    }

    private func explanation(_ error: String) -> String {
        let refused = error.hasPrefix("GitHub 403") || error.hasPrefix("GitHub 404")
        if refused {
            return
                "GitHub shows notifications only to classic tokens with the repo or notifications scope. Add one in Settings (⌘,)."
        }

        return error
    }
}

private struct NoticeRow: View {
    let notice: GitHubNotice
    let opening: Bool
    let open: (GitHubNotice) -> Void
    let markRead: (GitHubNotice) -> Void
    @ViewState private var hovered = false

    private var symbol: String {
        if notice.isPull { return "pull-request" }
        return "description"
    }

    private var openHelp: String {
        if notice.isPull { return "Open" }
        return "Open in browser"
    }

    private var place: String {
        if let number = notice.number { return "\(notice.repository.full_name)#\(number)" }
        return notice.repository.full_name
    }

    private var fill: Color {
        if hovered { return .rowHover }
        return .clear
    }

    var body: some View {
        HStack(spacing: Space.m) {
            Button {
                open(notice)
            } label: {
                HStack(spacing: Space.m) {
                    Symbol(symbol).foregroundStyle(Color.muted)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: notice.subject.title)
                            .font(.geist(.body, .medium))
                            .foregroundStyle(Color.text)
                            .lineLimit(1)
                        Text(verbatim: place)
                            .foregroundStyle(Color.muted)
                            .lineLimit(1)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    if opening { ProgressView().controlSize(.mini) }
                    Tag(notice.label.text, notice.label.tint)
                    Text(ago(notice.updated_at))
                        .foregroundStyle(Color.muted)
                        .frame(width: 40, alignment: .trailing)
                        .help(notice.updated_at.formatted(date: .abbreviated, time: .shortened))
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(openHelp)
            IconButton(symbol: "check", help: "Mark as read") { markRead(notice) }
        }
        .font(.numeric)
        .padding(.horizontal, Space.l)
        .frame(height: 64)
        .background(fill)
        .animation(Motion.hover, value: hovered)
        .edge(.bottom, .rowLine)
        .onHover { hovered = $0 }
    }
}
