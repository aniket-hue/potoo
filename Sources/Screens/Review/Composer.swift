import SwiftUI

/// The comment panel: drawn over the PR screen like a canvas dropdown, not a system sheet.
struct Composer: View {
    let pr: Pull
    let sha: String
    let target: Target?
    /// The lines a suggestion would replace, or nil where GitHub allows none.
    var code: String?
    /// The code the comment is about, shown above the text box.
    var lines: [PatchLine] = []
    /// The waiting comment being edited.
    var editing: PendingNote?
    /// Keeps the text for the review. Nil for a comment on the whole PR.
    var add: ((String) -> Void)?
    let close: () -> Void
    /// Text brought back after a refresh or a restart.
    var restored = ""
    /// The PR moved on since that text was written.
    var outdated = false
    var typed: (String) -> Void = { _ in }
    let sent: (Note) -> Void
    @ViewState private var text = ""
    @ViewState private var sending = false
    @ViewState private var preview = false
    @ViewState private var error: String?
    @FocusState private var focused: Bool

    private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var addLabel: String {
        if editing == nil { return "Add to review" }
        return "Save"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    if let target {
                        Text("Comment on \(target.label)")
                            .font(.geist(.body, .semibold))
                            .foregroundStyle(Color.text)
                        PathLabel(path: target.path)
                    } else {
                        Text("Comment on \(pr.id)")
                            .font(.geist(.body, .semibold))
                            .foregroundStyle(Color.text)
                        Text("Posts to the PR conversation").foregroundStyle(Color.muted)
                    }
                }

                Spacer()
                Segmented(options: [("Write", false), ("Preview", true)], selection: $preview)
            }
            .padding(.horizontal, Space.l)
            .frame(height: 60)
            .edge(.bottom)
            if !lines.isEmpty {
                ThinScroll { CodeExcerpt(rows: lines, wrap: false) }
                    .frame(height: min(CGFloat(lines.count) * CodeExcerpt.rowHeight, 180))
                    .edge(.bottom)
            }

            MarkdownEditor(
                text: $text,
                preview: preview,
                prompt: "Leave a comment. Markdown works.",
                height: 220,
                focused: $focused
            ).disabled(sending)
            if outdated {
                Notice("The PR changed after you wrote this. Check the line before sending.", .amber).padding(
                    .horizontal,
                    Space.s
                ).edge(.top)
            }

            if let error { Notice(error, .coral).padding(.horizontal, Space.s).edge(.top) }
            HStack(spacing: Space.s) {
                if let code {
                    Button("Suggest change") { suggest(code) }
                        .buttonStyle(StudioButton())
                        .keyboardShortcut("g")
                        .disabled(sending || preview)
                        .help("Puts the lines in the comment. Edit them, and the author can accept with one click  ⌘G")
                } else if add == nil {
                    KeyHint("⌘↵", "Post")
                }

                if sending { ProgressView().controlSize(.mini) }
                Spacer()
                Button("Cancel") { close() }
                    .buttonStyle(StudioButton())
                    .keyboardShortcut(.cancelAction)
                    .disabled(sending)
                if let add {
                    if editing == nil {
                        Button("Comment now") { post() }
                            .buttonStyle(StudioButton())
                            .disabled(sending || empty)
                            .help("Posts this one right away")
                    }

                    Button(addLabel) {
                        add(text)
                        close()
                    }.buttonStyle(StudioButton(primary: true))
                        .keyboardShortcut(.return, modifiers: .command)
                        .disabled(sending || empty)
                        .help("Waits on this Mac until you send the review  ⌘↵")
                } else {
                    Button("Comment") { post() }.buttonStyle(StudioButton(primary: true))
                        .keyboardShortcut(.return, modifiers: .command)
                        .disabled(sending || empty)
                }
            }
            .padding(.horizontal, Space.l)
            .frame(height: 52)
            .edge(.top)
        }
        .frame(width: 640)
        .dropdownChrome(fill: .surface)
        .onAppear {
            focused = true
            text = editing?.body ?? restored
        }
        .onChange(of: text) { typed(text) }
    }

    private func suggest(_ code: String) {
        if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
        text += suggestion(code)
    }

    private func post() {
        guard !sending else { return }
        sending = true
        Task {
            defer { sending = false }
            do {
                let note = try await GitHub.post(pr, commit: sha, body: text, target: target)
                sent(note)
                SavedReplies.sent(pr) { $0.comment = nil }
                close()
            } catch { self.error = error.localizedDescription }
        }
    }
}
