import SwiftUI

struct CommitList: View {
    let pr: Pull
    @ViewState private var commits: [HistoryCommit]?
    @ViewState private var error: String?

    private var countText: String {
        guard let commits else { return "" }
        return "\(commits.count)"
    }

    var body: some View {
        PageHeader(title: "Commits", detail: countText) { EmptyView() }
        Group {
            if let error {
                Notice(error, .coral)
            } else if let commits {
                VStack(spacing: 0) {
                    ForEach(Array(commits.enumerated()), id: \.element.id) { index, commit in
                        row(commit).edge(.top, topLine(index))
                    }
                }.card()
            } else {
                ProgressView().controlSize(.small)
            }
        }.task {
            do { commits = try await GitHub.pages(pr.endpoint + "/commits") } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func topLine(_ index: Int) -> Color {
        if index == 0 { return .clear }
        return .rowLine
    }

    private func row(_ commit: HistoryCommit) -> some View {
        let lines = commit.commit.message.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
        let subject = String(lines[0])
        var rest = ""
        if lines.count > 1 { rest = lines[1].trimmingCharacters(in: .whitespacesAndNewlines) }
        let who = commit.author?.login ?? commit.commit.author?.name ?? "unknown"
        return HStack(alignment: .top, spacing: Space.m) {
            Avatar(handle: who, size: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: subject)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.text)
                    .lineLimit(2)
                if !rest.isEmpty {
                    Text(verbatim: rest)
                        .font(.label)
                        .foregroundStyle(Color.muted)
                        .lineLimit(4)
                }

                HStack(spacing: 0) {
                    Text(verbatim: who).foregroundStyle(Color.soft)
                    if let date = commit.commit.author?.date {
                        Text("  ·  \(ago(date))").foregroundStyle(Color.muted)
                            .help(date.formatted(date: .abbreviated, time: .shortened))
                    }
                }.font(.numeric)
            }.textSelection(.enabled)
            Spacer(minLength: 12)
            Link(destination: commit.html_url) {
                CodeTag(String(commit.sha.prefix(7)))
            }.help("Open commit on GitHub")
        }
        .font(.geist(.body))
        .padding(Space.m)
    }
}
