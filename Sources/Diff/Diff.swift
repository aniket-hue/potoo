import SwiftUI

struct Diff: View {
    let change: Change
    let layout: DiffLayout
    /// Nil for local edits, which have no comments.
    let pr: Pull?
    let sha: String
    let cache: LineCache
    @Binding var notes: CommentIndex
    @Binding var threads: [String: Thread]
    @Binding var drafts: [Int: String]
    /// This file's comments that wait for the review.
    let pending: [PendingNote]
    let edit: (PendingNote) -> Void
    let remove: (PendingNote) -> Void
    let hover: LineHover
    let scroll: SideScroll
    let selecting: CodeSelection
    var empty = "GitHub returned no text patch for this file."
    let comment: ((Target) -> Void)?
    /// The patch that `lines` came from.
    @ViewState private var read: String?
    @ViewState private var lines: [PatchLine]?
    @ViewState private var widest = ""
    @ViewState private var pairs: [Pair] = []
    @Environment(\.isEnabled) private var active
    private var code = CodePreferences()
    @AppStorage("highlightWords") private var highlightWords = true
    @ViewState private var gutter = Gutter()
    @GestureState private var selection: Target?

    /// Nil while the diff is disabled, so nothing is read then.
    private var patchToRead: String? {
        if !active { return nil }
        return change.patch ?? ""
    }

    var body: some View {
        let roots = notes.roots[change.filename] ?? [:]
        LazyVStack(alignment: .leading, spacing: 0) {
            if let lines, !lines.isEmpty {
                if layout == .split {
                    ForEach(pairs) { pair in
                        VStack(alignment: .leading, spacing: 0) {
                            if let row = pair.left, row.left == nil && row.right == nil {
                                header(row)
                            } else {
                                HStack(alignment: .top, spacing: 0) {
                                    cell(pair.left, old: true, other: pair.right)
                                    Color.rowLine.frame(width: 1)
                                    cell(pair.right, old: false, other: pair.left)
                                }
                            }

                            below(pair.left?.left, pair.right?.right, roots)
                        }
                    }
                } else {
                    ForEach(lines) { row in
                        VStack(alignment: .leading, spacing: 0) {
                            if row.left == nil && row.right == nil {
                                header(row)
                            } else {
                                cell(row, old: row.right == nil, other: nil)
                            }

                            below(row.left, row.right, roots)
                        }
                    }
                }
            } else if lines == nil {
                ProgressView()
                    .controlSize(.small)
                    .padding(Space.m)
            } else {
                Notice(empty).padding(Space.xs)
            }
        }

        // The layouts share row ids, so without this SwiftUI keeps the old layout's rows.
        .id(layout)
        .background(Color.lowest)
        .coordinateSpace(name: change.filename)
        .onAppear { if lines != nil { measure() } }
        // A collapsed file has nothing to scroll, so its bar goes away with it.
        .onDisappear { scroll.setContent(change.filename, 0) }
        .onChange(of: code.style) { measure() }
        .onChange(of: code.wrap) { measure() }
        .task(id: patchToRead) {
            guard let patch = patchToRead, read != patch else { return }
            let work = Task.detached {
                let lines = PatchLine.parse(patch)
                return (lines, Pair.make(lines), PatchLine.widest(lines))
            }

            let parsed = await withTaskCancellationHandler(operation: { await work.value }, onCancel: { work.cancel() })
            guard !Task.isCancelled else { return }
            read = patch
            pairs = parsed.1
            lines = parsed.0
            widest = parsed.2
            measure()
        }
    }

    private func measure() {
        var width: CGFloat = 0
        if !code.wrap {
            width =
                ceil(NSAttributedString(string: widest, attributes: [.font: code.style.font]).size().width) + Space.l
        }

        scroll.setContent(change.filename, width)
    }

    private func header(_ row: PatchLine) -> some View {
        Text(verbatim: row.text)
            .font(.metadata)
            .foregroundStyle(Color.muted)
            .padding(.horizontal, Space.m)
            .frame(maxWidth: .infinity, minHeight: Size.small, alignment: .leading)
            .background(Color.rail)
            .edge(.bottom, .rowLine)
    }

    /// The comments under a row, for its old and its new line number.
    @ViewBuilder private func below(_ left: Int?, _ right: Int?, _ roots: [String: [Note]]) -> some View {
        comments(roots["LEFT-\(left ?? -1)"] ?? [])
        comments(roots["RIGHT-\(right ?? -1)"] ?? [])
        waiting(left, right)
    }

    private func side(old: Bool) -> String {
        if old { return "LEFT" }
        return "RIGHT"
    }

    private func highlight(_ target: Target) -> Color {
        if selection?.contains(target) == true { return .studioAccent.opacity(0.22) }
        return .clear
    }

    /// The line to compare word by word, if the user wants changed words marked.
    private func compared(_ other: PatchLine?) -> PatchLine? {
        if highlightWords { return other }
        return nil
    }

    @ViewBuilder private func cell(_ row: PatchLine?, old: Bool, other: PatchLine?) -> some View {
        if let row, let line = row.number(old: old) {
            let target = Target(path: change.filename, line: line, side: side(old: old), hunk: row.hunk)
            CodeLine(
                style: code.style,
                numbers: code.lineNumbers,
                wrap: code.wrap,
                cache: cache,
                row: row,
                other: compared(other),
                old: old,
                layout: layout,
                target: target,
                hover: hover,
                scroll: scroll,
                gutter: gutter,
                drag: $selection,
                selecting: selecting,
                select: { select(from: target, at: $0) },
                comment: comment
            ).equatable()
                .background(highlight(target))
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Color.rail.opacity(0.6).frame(maxWidth: .infinity, minHeight: code.style.rowHeight)
        }
    }

    /// Moves the text selection to the pointer. Rows are found by height, because threads sit between them.
    private func select(from start: Target, at point: CGPoint) {
        var side: String?
        if layout == .split { side = start.side }
        guard let lines, let end = gutter.row(at: point.y, side: side) else { return }
        let old = end.target.side == "LEFT"
        guard let row = lines.first(where: { $0.number(old: old) == end.target.line }) else { return }
        var x = point.x - end.frame.minX
        if !code.wrap { x += scroll.offset(change.filename) }
        let text = CodeLayout(row.code, font: code.style.font, wrap: code.wrap, size: end.frame.size)
        let offset = text.offset(at: CGPoint(x: x, y: point.y - end.frame.minY))
        selecting.drag(row, at: offset, path: change.filename, column: .init(layout, side: start.side), lines: lines)
    }

    private func isWaiting(_ target: Target, _ left: Int?, _ right: Int?) -> Bool {
        if target.side == "LEFT" { return target.line == left }
        return target.line == right
    }

    private func waiting(_ left: Int?, _ right: Int?) -> some View {
        ForEach(pending.filter { isWaiting($0.target, left, right) }) { note in
            PendingCard(note: note, edit: { edit(note) }, remove: { remove(note) })
        }
    }

    @ViewBuilder private func comments(_ roots: [Note]) -> some View {
        if let pr {
            ForEach(roots) { root in
                InlineThread(
                    pr: pr,
                    sha: sha,
                    root: root,
                    replies: notes.replies[root.id] ?? [],
                    thread: threads[root.node_id],
                    drafts: $drafts,
                    sent: { notes.append($0) }
                ) {
                    threads[root.node_id]?.isResolved = true
                }
                .card(.surface)
                .padding(Space.m)
                .background(Color.canvas)
            }
        }
    }
}
