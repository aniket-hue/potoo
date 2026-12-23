import Foundation

struct CommentIndex {
    private(set) var all: [Note] = []
    private(set) var roots: [String: [String: [Note]]] = [:]
    private(set) var replies: [Int: [Note]] = [:]

    mutating func append(_ note: Note) {
        all.append(note)
        if let parent = note.in_reply_to_id {
            replies[parent, default: []].append(note)
        } else if let path = note.path, let line = note.line, let side = note.side {
            roots[path, default: [:]]["\(side)-\(line)", default: []].append(note)
        }
    }
}
