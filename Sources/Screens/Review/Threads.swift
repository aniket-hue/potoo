import SwiftUI

/// One comment, like the canvas thread: avatar, author · time · line, rendered markdown.
struct NoteView: View {
    let note: Note

    var body: some View {
        let login = note.user?.login ?? "GitHub"
        HStack(alignment: .top, spacing: Space.s) {
            Avatar(handle: login, size: 28)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 0) {
                    Text(verbatim: login)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.text)
                    if login.hasSuffix("[bot]") { Tag("Bot").padding(.leading, 6) }
                    switch note.verdict {
                    case "APPROVED": Tag("Approved", .mint).padding(.leading, 6)
                    case "CHANGES_REQUESTED": Tag("Asked for changes", .amber).padding(.leading, 6)
                    case "DISMISSED": Tag("Review dismissed").padding(.leading, 6)
                    default: EmptyView()
                    }

                    Text("  ·  \(ago(note.created_at))")
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                        .help(note.created_at.formatted(date: .abbreviated, time: .shortened))
                }.frame(height: 28)
                if !note.body.isEmpty { Markdown(source: note.body) }
            }
        }
        .font(.geist(.body))
        .padding(.horizontal, Space.m)
        .padding(.top, Space.s)
        .padding(.bottom, Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ThreadCode: View {
    let note: Note

    // GitHub's saved hunk ends at the original comment, even after the file changes.
    private var context: ArraySlice<PatchLine> {
        guard let hunk = note.diff_hunk else { return [] }
        let rows = PatchLine.parse(hunk).filter { $0.left != nil || $0.right != nil }
        let first = note.original_start_line ?? note.start_line
        if let first,
            let index = rows.firstIndex(where: { row in
                if (note.start_side ?? note.side) == "LEFT" { return row.left == first }
                return row.right == first
            })
        {
            return rows[max(0, index - 2)...]
        }

        return rows.suffix(5)
    }

    var body: some View {
        let rows = Array(context)
        if !rows.isEmpty { CodeExcerpt(rows: rows).edge(.bottom) }
    }
}

/// A few diff lines outside the diff: above a thread, or above the comment being written.
struct CodeExcerpt: View {
    let rows: [PatchLine]
    var wrap = true
    private var code = CodePreferences()

    init(rows: [PatchLine], wrap: Bool = true) {
        self.rows = rows
        self.wrap = wrap
    }

    static var rowHeight: CGFloat { CodePreferences().style.rowHeight + 4 }

    private var lineLimit: Int? {
        if wrap { return nil }
        return 1
    }

    private var height: CGFloat? {
        if wrap { return nil }
        return Self.rowHeight
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if code.lineNumbers {
                        Text(row.left.map(String.init) ?? "").frame(width: 40, alignment: .trailing)
                        Text(row.right.map(String.init) ?? "").frame(width: 40, alignment: .trailing)
                    }

                    Text(AttributedString(Syntax.paint(row.text, style: code.style))).lineLimit(lineLimit)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(Font(code.style.font))
                .foregroundStyle(Color.muted)
                .padding(.trailing, Space.m)
                .padding(.vertical, 2)
                .frame(height: height)
                .background(row.color)
            }
        }.background(Color.lowest)
    }
}

struct InlineThread: View {
    let pr: Pull
    let sha: String
    let root: Note
    let replies: [Note]
    let thread: Thread?
    @Binding var drafts: [Int: String]
    let sent: (Note) -> Void
    let resolved: () -> Void
    @ViewState private var busy = false
    @ViewState private var error: String?
    @FocusState private var focus: Bool

    var body: some View {
        VStack(spacing: 0) {
            NoteView(note: root)
            ForEach(replies) { NoteView(note: $0).edge(.top, .rowLine) }
            if let error { Notice(error, .coral) }
            HStack(alignment: .bottom, spacing: Space.s) {
                TextField(
                    "",
                    text: Binding(get: { drafts[root.id] ?? "" }, set: { drafts[root.id] = $0 }),
                    prompt: Text("Reply…").foregroundStyle(Color.muted),
                    axis: .vertical
                )
                .textFieldStyle(.plain)
                .foregroundStyle(Color.text)
                .lineLimit(1...8)
                .padding(.vertical, 6)
                .inputChrome(focused: focus)
                .focused($focus)
                .onKeyPress { key in
                    guard key.key == .return, key.modifiers.contains(.command) else { return .ignored }
                    post()
                    return .handled
                }

                if thread?.isResolved == true {
                    Tag("Resolved", .mint).frame(height: Size.control)
                } else if thread?.viewerCanResolve == true {
                    Button("Resolve") { resolve() }.buttonStyle(StudioButton())
                }

                Button("Reply") { post() }.buttonStyle(StudioButton(primary: true))
                    .disabled(bodyText.isEmpty)
                    .help("Reply  ⌘↵")
            }
            .disabled(busy)
            .padding(Space.s)
            .font(.label)
            .edge(.top)
        }
    }

    private var bodyText: String { (drafts[root.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }

    private func resolve() {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await GitHub.resolve(pr, root: root)
                error = nil
                resolved()
            } catch { self.error = error.localizedDescription }
        }
    }

    private func post() {
        guard !busy, !bodyText.isEmpty else { return }
        let text = bodyText
        busy = true
        Task {
            defer { busy = false }
            do {
                let reply = try await GitHub.reply(pr, root: root, sha: sha, body: text)
                sent(reply)
                drafts[root.id] = nil
                SavedReplies.sent(pr) { $0.replies[root.id] = nil }
                error = nil
            } catch { self.error = "Reply unconfirmed. Check GitHub before retrying. \(error.localizedDescription)" }
        }
    }
}
