import SwiftUI

private func rowHeight(compact: Bool) -> CGFloat {
    if compact { return 52 }
    return 64
}

struct PullRow: View {
    /// Shared with the table header, so headings sit exactly over their values.
    enum Column {
        static let ci: CGFloat = 20, review: CGFloat = 136, size: CGFloat = 100, notes: CGFloat = 44,
            updated: CGFloat = 60
    }

    @ViewState private var hovered = false
    @AppStorage("compactRows") private var compactRows = false
    let pr: Pull
    let highlighted: Bool
    /// The PR this one is built on, when it is in the list too.
    let parent: Pull?
    let depth: Int
    @Binding var checked: Bool
    let requesting: Bool
    let open: () -> Void
    let request: () -> Void

    private var decision: (text: String, tint: Color) {
        guard let detail = pr.details else { return ("–", .muted) }
        switch detail.reviewDecision {
        case "APPROVED": return ("Approved", .mint)
        case "CHANGES_REQUESTED": return ("Changes requested", .amber)
        default:
            if !detail.reviewers.isEmpty { return ("Requested", .link) }
            return ("Not reviewed", .muted)
        }
    }

    // Mark, tint and tooltip for the CI dot, as on the canvas.
    private var ci: (symbol: String, tint: Color, help: String) {
        switch pr.details?.ci {
        case "SUCCESS": return ("check-circle", .mint, "Checks passing")
        case "FAILURE", "ERROR": return ("cancel", .coral, "Checks failing")
        case "PENDING", "EXPECTED": return ("pending", .amber, "Checks running")
        default: return ("", .muted, "No check information")
        }
    }

    var body: some View {
        let reviewers = pr.details?.reviewers.joined(separator: ", ") ?? ""
        HStack(spacing: Space.m) {
            SelectBox(label: "Select \(pr.id)", isOn: $checked)
            Group {
                if ci.symbol.isEmpty {
                    Color.clear.frame(height: 18)
                } else {
                    Symbol(ci.symbol).foregroundStyle(ci.tint)
                }
            }
            .frame(width: Column.ci)
            .help(ci.help)
            Button(action: open) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Space.s) {
                        Text(verbatim: pr.title)
                            .font(.geist(.body, .medium))
                            .foregroundStyle(Color.text)
                            .lineLimit(1)
                        if let parent { Tag("On #\(parent.number)", .link).help("Built on " + parent.title) }
                        if pr.details?.mergeable == "CONFLICTING" { Tag("Conflicts", .coral) }
                        if pr.isDraft == true { Tag("Draft") }
                        if pr.state == "closed" { Tag("Closed") }
                    }.frame(height: 22)
                    Text(verbatim: "\(pr.id)  ·  \(pr.author?.login ?? "GitHub")")
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                        .lineLimit(1)
                }.padding(.leading, CGFloat(min(depth, 5)) * Space.xl)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(pr.title + "\n⌘-click opens it in a background tab")
            Text(decision.text)
                .font(.label)
                .foregroundStyle(decision.tint)
                .lineLimit(1)
                .frame(width: Column.review, alignment: .leading)
                .help(reviewers)
            Group {
                if let detail = pr.details {
                    DiffStat(added: detail.additions, removed: detail.deletions)
                } else {
                    Text("–").foregroundStyle(Color.muted)
                }
            }.frame(width: Column.size, alignment: .trailing)
            Text(comments).foregroundStyle(Color.muted)
                .frame(width: Column.notes, alignment: .trailing)
            Text(ago(pr.updatedAt))
                .foregroundStyle(Color.muted)
                .frame(width: Column.updated, alignment: .trailing)
                .help(pr.updatedAt.formatted(date: .abbreviated, time: .shortened))
            IconButton(symbol: "person-add", help: "Request review  R", active: requesting, action: request)
                .accessibilityLabel("Request review for \(pr.id)")
                .disabled(pr.state != "open").dropdownAnchor(pr.id)
        }
        .font(.numeric)
        .padding(.horizontal, Space.l)
        .frame(height: rowHeight(compact: compactRows))
        .background(background)
        .animation(Motion.hover, value: hovered)
        .edge(.bottom, .rowLine)
        .onHover { hovered = $0 }
    }

    private var comments: LocalizedStringKey {
        if pr.commentsCount == 0 { return "–" }
        return "\(pr.commentsCount)"
    }

    private var background: Color {
        if checked { return .surface }
        if highlighted || hovered || requesting { return .rowHover }
        return .clear
    }
}

/// The shape of a row while the first page loads, so the list doesn't jump when it arrives.
struct PullRowSkeleton: View {
    @AppStorage("compactRows") private var compactRows = false
    @ViewState private var dim = false

    private var opacity: Double {
        if dim { return 0.5 }
        return 1
    }

    var body: some View {
        HStack(spacing: Space.m) {
            bar(18, 18)
            bar(18, 18)
            VStack(alignment: .leading, spacing: Space.s) {
                bar(320, 12)
                bar(160, 10)
            }.frame(maxWidth: .infinity, alignment: .leading)
            bar(PullRow.Column.review - Space.xl, 12)
            bar(PullRow.Column.size - Space.xl, 12)
        }
        .padding(.horizontal, Space.l)
        .frame(height: rowHeight(compact: compactRows))
        .edge(.bottom, .rowLine)
        .opacity(opacity)
        .accessibilityHidden(true)
        .onAppear {
            guard let pulse = Motion.page else { return }
            withAnimation(pulse.speed(0.3).repeatForever(autoreverses: true)) { dim = true }
        }
    }

    private func bar(_ width: CGFloat, _ height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: Radius.small)
            .fill(Color.high)
            .frame(width: width, height: height)
    }
}

/// "now", "12m", "3h", "4d", "2w", "5mo", "1y": fits the Updated column.
func ago(_ date: Date) -> String {
    let seconds = Int(Date().timeIntervalSince(date))
    let minutes = seconds / 60, hours = minutes / 60, days = hours / 24
    if minutes < 1 { return "now" }
    if hours < 1 { return "\(minutes)m" }
    if days < 1 { return "\(hours)h" }
    if days < 14 { return "\(days)d" }
    if days < 60 { return "\(days / 7)w" }
    if days < 365 { return "\(days / 30)mo" }
    return "\(days / 365)y"
}

/// 4,912 reads as 4.9k so the Size column never clips.
func compact(_ count: Int) -> String {
    if count < 1000 { return "\(count)" }
    return String(format: "%.1fk", Double(count) / 1000)
}
