import Foundation

struct Target: Hashable, Codable {
    let path: String
    let line: Int
    let side: String
    let hunk: Int
    var start: Int?

    func contains(_ target: Target) -> Bool {
        side == target.side && hunk == target.hunk && ((start ?? line)...line).contains(target.line)
    }

    var label: String {
        if let start { return "lines \(start)–\(line)" }
        return "line \(line)"
    }
}
