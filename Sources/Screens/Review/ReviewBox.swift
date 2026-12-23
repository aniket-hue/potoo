import SwiftUI

/// Everything written for this PR, sent to GitHub as one review.
struct ReviewBox: View {
    let pr: Pull
    let sha: String
    let choices: [Verdict]
    let sending: Bool
    @Binding var review: PendingReview
    @Binding var verdict: Verdict
    /// Names the files not read yet, or empty.
    let unread: String
    let edit: (PendingNote) -> Void
    let close: () -> Void
    let submit: () -> Void
    @ViewState private var preview = false
    @FocusState private var focused: Bool

    /// Why sending is off, or nil when GitHub would accept it.
    private var missing: String? {
        if verdict == .changes && review.text.isEmpty { return "Say what should change" }
        if verdict == .comment && review.isEmpty { return "Write something first" }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            MarkdownEditor(
                text: $review.body,
                preview: preview,
                prompt: "Summary. Markdown works.",
                height: 140,
                focused: $focused
            )
            .disabled(sending)
            waitingComments

            if verdict == .approve && !unread.isEmpty {
                Notice(unread, .amber)
                    .padding(.horizontal, Space.s)
                    .edge(.top)
            }

            footer
        }
        .frame(width: 680)
        .dropdownChrome(fill: .surface)
        .onAppear { focused = true }
    }

    private var header: some View {
        HStack(spacing: Space.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Review \(pr.id)")
                    .font(.geist(.body, .semibold))
                    .foregroundStyle(Color.text)
                Text("Sends the summary and every waiting comment together").foregroundStyle(Color.muted)
            }

            Spacer()
            Segmented(options: [("Write", false), ("Preview", true)], selection: $preview)
        }
        .padding(.horizontal, Space.l)
        .frame(height: 60)
        .edge(.bottom)
    }

    @ViewBuilder private var waitingComments: some View {
        if !review.notes.isEmpty {
            if review.sha != sha {
                Notice("The PR changed after you wrote some of these. Check their lines before sending.", .amber)
                    .padding(.horizontal, Space.s)
                    .edge(.top)
            }

            ThinScroll {
                VStack(spacing: 0) { ForEach(review.notes) { row($0) } }
            }
            .frame(height: min(CGFloat(review.notes.count) * 52, 208))
            .edge(.top)
        }
    }

    private var footer: some View {
        HStack(spacing: Space.s) {
            Segmented(options: choices.map { ($0.label, $0) }, selection: $verdict).disabled(sending)
            Spacer(minLength: Space.s)
            if sending {
                ProgressView().controlSize(.mini)
            } else if let missing {
                Text(missing)
                    .font(.geist(.caption))
                    .foregroundStyle(Color.muted)
                    .lineLimit(1)
            }

            Button("Cancel", action: close)
                .buttonStyle(StudioButton())
                .keyboardShortcut(.cancelAction)
                .disabled(sending)
            Button("Send", action: submit)
                .buttonStyle(StudioButton(primary: true))
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(sending || missing != nil)
                .help("Send review  ⌘↵")
        }
        .padding(.horizontal, Space.l)
        .frame(height: 52)
        .edge(.top)
    }

    private func row(_ note: PendingNote) -> some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    PathLabel(path: note.target.path)
                    Text(note.target.label)
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                        .fixedSize()
                }

                Text(verbatim: note.body.split(separator: "\n").first.map(String.init) ?? "")
                    .foregroundStyle(Color.soft)
                    .lineLimit(1)
            }

            Spacer(minLength: Space.s)
            Button("Edit") { edit(note) }.buttonStyle(StudioButton(small: true))
            IconButton(symbol: "close", help: "Delete comment", small: true) {
                review.notes.removeAll { $0.id == note.id }
            }
        }
        .padding(.horizontal, Space.l)
        .frame(height: 52)
        .edge(.bottom, .rowLine)
        .disabled(sending)
    }
}
