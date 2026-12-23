import SwiftUI

extension Review {
    func fileHeader(_ change: Change) -> some View {
        let open = !store.collapsed.contains(change.filename)
        let comments = store.notes.roots[change.filename]?.values.reduce(0) { $0 + $1.count } ?? 0
        var pathHelp = change.filename
        if let oldName = change.previous_filename { pathHelp = "\(oldName) → \(change.filename)" }
        var bottomLine = Color.clear
        if open { bottomLine = .border }
        return HStack(spacing: Space.s) {
            FoldButton(open: open) {
                if open { store.collapsed.insert(change.filename) } else { store.collapsed.remove(change.filename) }
            }

            PathLabel(path: change.filename).help(pathHelp)
            DiffStat(added: change.additions, removed: change.deletions)
            if isGenerated(change) { Tag("Generated") }
            if change.filename == store.resumed, !store.viewed.contains(change.filename) {
                Tag("You stopped here", .link)
            }

            if comments > 0 {
                HStack(spacing: Space.xs) {
                    Symbol("chat-bubble")
                    Text("\(comments)")
                }
                .font(.numeric)
                .foregroundStyle(Color.muted)
                .fixedSize()
                .help("\(comments) comment threads")
            }

            Spacer(minLength: Space.s)
            if change.status != "removed", change.sha != nil {
                Button("Whole file") {
                    select(change.filename)
                    showFile = true
                }
                .buttonStyle(StudioButton(small: true))
                .help("Whole file  ⌘D")
                .shownOnHover(always: store.selected == change.filename)
            }

            SelectBox(
                label: "Viewed",
                title: "Viewed",
                isOn: Binding(
                    get: { store.viewed.contains(change.filename) },
                    set: { _ in toggleViewed(change.filename) }
                )
            ).help("Mark viewed  V")
        }
        .padding(.leading, Space.s)
        .padding(.trailing, Space.m)
        .frame(height: 44)
        .background(Color.surface)
        .edge(.bottom, bottomLine)
        .hoverScope()
    }
}
