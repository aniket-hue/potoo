import SwiftUI

struct PatchLine: Identifiable {
    let id: Int
    let text: String
    let hunk: Int
    let left: Int?
    let right: Int?

    var color: Color {
        if left == nil && right == nil { return .clear }
        if left == nil { return .added }
        if right == nil { return .removed }
        return .clear
    }

    var gutterColor: Color {
        if left == nil { return .addedGutter }
        if right == nil { return .removedGutter }
        return .clear
    }

    /// The line number before the change or after it.
    func number(old: Bool) -> Int? {
        if old { return left }
        return right
    }

    /// The line that needs the most room, for the sideways scroll.
    // ponytail: ranks by estimated columns (tab 4, non-ASCII 2), measure every line if one still gets cut.
    static func widest(_ lines: [PatchLine]) -> String {
        var widest = ""
        var most = 0
        for line in lines where line.left != nil || line.right != nil {
            let columns = columns(line.text)
            if columns > most {
                widest = line.text
                most = columns
            }
        }

        return String(widest.dropFirst())
    }

    private static func columns(_ text: String) -> Int {
        var total = 0
        for scalar in text.unicodeScalars {
            if scalar == "\t" {
                total += 4
            } else if scalar.isASCII {
                total += 1
            } else {
                total += 2
            }
        }

        return total
    }

    static func parse(_ patch: String) -> [PatchLine] {
        guard !patch.isEmpty else { return [] }
        var hunk = 0
        var old = 0
        var new = 0
        var rows: [PatchLine] = []
        for (index, line) in patch.utf8.split(separator: 10, omittingEmptySubsequences: false).enumerated() {
            if Task.isCancelled { return [] }
            var bytes = line
            // A Windows line ending would draw as a second, empty line.
            if bytes.last == 13 { bytes.removeLast() }
            let text = String(decoding: bytes, as: UTF8.self)
            var left: Int?
            var right: Int?
            switch text.first {
            case "@":
                let parts = text.split(separator: " ")
                guard parts.count >= 4, parts[0] == "@@", parts[3] == "@@",
                    let a = Int(parts[1].dropFirst().prefix(while: { $0 != "," })),
                    let b = Int(parts[2].dropFirst().prefix(while: { $0 != "," }))
                else { return [] }
                hunk = index
                old = a
                new = b
            case "-":
                left = old
                old += 1
            case "+":
                right = new
                new += 1
            case " ":
                left = old
                right = new
                old += 1
                new += 1
            default: break
            }

            rows.append(PatchLine(id: index, text: text, hunk: hunk, left: left, right: right))
        }

        return rows
    }
}

extension PatchLine {
    /// The line without its diff marker.
    var code: String { String(text.dropFirst()) }

    func belongs(to column: CodeSelection.Column) -> Bool {
        switch column {
        case .both: return left != nil || right != nil
        case .old: return left != nil
        case .new: return right != nil
        }
    }
}
