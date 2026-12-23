import Foundation

/// The comments that wait for the review, and the code they are about.
extension ReviewStore {
    func keep(_ text: String, _ target: Target, _ old: PendingNote?, sha: String) {
        if let index = pending.notes.firstIndex(where: { $0.id == old?.id }) {
            pending.notes[index].body = text
            return
        }

        if pending.notes.isEmpty { pending.sha = sha }
        pending.notes.append(PendingNote(target: target, body: text))
    }

    func remove(_ note: PendingNote) { pending.notes.removeAll { $0.id == note.id } }

    /// The chosen lines with two more on each side, so the code stays in view while you write about it.
    func context(for target: Target?) -> [PatchLine] {
        guard let target, let patch = changes.first(where: { $0.filename == target.path })?.patch else { return [] }
        let rows = PatchLine.parse(patch).filter { $0.left != nil || $0.right != nil }
        let wanted = (target.start ?? target.line)...target.line
        let hits = rows.indices.filter { index in
            var line = rows[index].right
            if target.side == "LEFT" { line = rows[index].left }
            guard let line else { return false }
            return wanted.contains(line)
        }

        guard let first = hits.first, let last = hits.last else { return [] }
        return Array(rows[max(0, first - 2)...min(rows.count - 1, last + 2)])
    }

    /// The new text of the chosen lines. GitHub takes no suggestions on removed lines.
    func code(for target: Target?) -> String? {
        guard let target, target.side == "RIGHT",
            let patch = changes.first(where: { $0.filename == target.path })?.patch
        else { return nil }
        let wanted = (target.start ?? target.line)...target.line
        let lines = PatchLine.parse(patch).filter { row in
            guard let line = row.right else { return false }
            return wanted.contains(line)
        }

        guard lines.count == wanted.count else { return nil }
        return lines.map { $0.text.dropFirst().replacingOccurrences(of: "\r", with: "") }.joined(separator: "\n")
    }
}
