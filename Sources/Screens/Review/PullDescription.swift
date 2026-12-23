import SwiftUI

/// The PR title, its branches and its text.
struct PullDescription: View {
    let pr: Pull
    let snapshot: Snapshot

    var body: some View {
        let author = snapshot.user?.login ?? pr.author?.login ?? "GitHub"
        PageHeader(title: pr.title) { EmptyView() }
        HStack(spacing: 6) {
            Avatar(handle: author)
            Text(verbatim: author)
                .fontWeight(.semibold)
                .foregroundStyle(Color.text)
            Text("wants to merge \(snapshot.commits) \(plural("commit", snapshot.commits)) into").foregroundStyle(
                Color.muted
            )
            CodeTag(snapshot.base.ref)
            Text("from").foregroundStyle(Color.muted)
            CodeTag(snapshot.head.ref)
            if let created = snapshot.created_at {
                Text("·  \(ago(created))")
                    .foregroundStyle(Color.muted)
                    .help(created.formatted(date: .abbreviated, time: .shortened))
            }
        }
        .font(.label)
        .lineLimit(1)
        Color.border.frame(height: 1)
        if let body = snapshot.body, !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Markdown(source: body)
        } else {
            Text("No description provided.")
                .font(.label)
                .foregroundStyle(Color.muted)
        }
    }
}
