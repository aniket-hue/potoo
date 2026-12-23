import SwiftUI

struct LogLine: Identifiable {
    enum Kind { case plain, heading, warning, error }
    let id: Int
    let text: String
    let kind: Kind

    // ponytail: shows 5,000 lines around the first error, load in pages if people need the rest here.
    static let limit = 5000

    static func parse(_ data: Data) -> (lines: [LogLine], cut: Bool) {
        let text = String(decoding: data, as: UTF8.self)
            .replacingOccurrences(of: "\u{1B}\\[[0-9;]*[A-Za-z]", with: "", options: .regularExpression)
        var lines: [LogLine] = []
        for (index, raw) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            var line = raw
            // Every line starts with a time like 2026-12-22T09:18:14.1234567Z.
            if let space = line.firstIndex(of: " ") {
                let time = line[..<space]
                if time.hasSuffix("Z") && time.contains("T") { line = line[line.index(after: space)...] }
            }

            if line.hasPrefix("##[endgroup]") { continue }
            var kind = Kind.plain
            for (mark, value) in [
                ("##[error]", Kind.error), ("##[warning]", .warning), ("##[group]", .heading), ("##[command]", .plain),
            ] where line.hasPrefix(mark) {
                line = line.dropFirst(mark.count)
                kind = value
            }

            lines.append(LogLine(id: index, text: String(line), kind: kind))
        }

        guard lines.count > limit else { return (lines, false) }
        let first = lines.firstIndex { $0.kind == .error } ?? lines.count
        let start = max(0, min(first - 500, lines.count - limit))
        return (Array(lines[start..<start + limit]), true)
    }

    var color: Color {
        switch kind {
        case .plain: return .soft
        case .heading: return .link
        case .warning: return .amber
        case .error: return .coral
        }
    }
}
