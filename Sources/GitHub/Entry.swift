import Foundation

struct Entry: Decodable {
    let path: String
    let type: String
    let sha: String?
    let size: Int?

    static func ordered(_ a: Entry, _ b: Entry) -> Bool {
        if (a.type == "tree") != (b.type == "tree") { return a.type == "tree" }
        return a.path.localizedStandardCompare(b.path) == .orderedAscending
    }
}
