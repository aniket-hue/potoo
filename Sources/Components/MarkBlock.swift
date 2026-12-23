import Foundation

struct MarkItem {
    let marker: String
    let text: String
    let depth: Int
    let task: Bool?
}

enum MarkBlock {
    case heading(Int, String)
    case paragraph(String)
    case quote(String)
    case code(String)
    /// Lines the author can accept on GitHub.
    case suggestion(String)
    case list([MarkItem])
    case table([[String]])
    case rule

    static func parse(_ source: String) -> [MarkBlock] {
        let text = source.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "<!--[\\s\\S]*?-->", with: "", options: .regularExpression)
        var blocks: [MarkBlock] = []
        var paragraph: [String] = [], quote: [String] = [], items: [MarkItem] = [], table: [[String]] = []
        var fence: [String]?
        var mark = "```", suggests = false

        func closeFence(_ code: [String]) {
            let text = code.joined(separator: "\n")
            if suggests { blocks.append(.suggestion(text)) } else { blocks.append(.code(text)) }
        }

        func close() {
            if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: "\n"))) }
            if !quote.isEmpty { blocks.append(.quote(quote.joined(separator: "\n"))) }
            if !items.isEmpty { blocks.append(.list(items)) }
            if !table.isEmpty { blocks.append(.table(table)) }
            paragraph = []
            quote = []
            items = []
            table = []
        }

        for raw in text.components(separatedBy: "\n") {
            if let code = fence {
                if raw.trimmingCharacters(in: .whitespaces).hasPrefix(mark) {
                    closeFence(code)
                    fence = nil
                } else {
                    fence = code + [raw]
                }

                continue
            }

            let line = html(raw)
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let indent = line.prefix { $0 == " " }.count

            if trimmed.hasPrefix("```") {
                close()
                fence = []
                mark = String(trimmed.prefix { $0 == "`" })
                suggests = trimmed.dropFirst(mark.count).hasPrefix("suggestion")
            } else if trimmed.isEmpty {
                close()
            } else if let match = trimmed.firstMatch(of: #/^(#{1,6})\s+(.*)$/#) {
                close()
                blocks.append(.heading(match.1.count, String(match.2)))
            } else if trimmed.firstMatch(of: #/^([-*_])(\s*\1){2,}$/#) != nil {
                close()
                blocks.append(.rule)
            } else if trimmed.hasPrefix(">") {
                if quote.isEmpty { close() }
                quote.append(String(trimmed.dropFirst()).trimmingCharacters(in: .whitespaces))
            } else if trimmed.hasPrefix("|") {
                if table.isEmpty { close() }
                let cells = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "| ")).split(
                    separator: "|",
                    omittingEmptySubsequences: false
                )
                .map { $0.trimmingCharacters(in: .whitespaces) }
                let isDivider = cells.allSatisfy { $0.firstMatch(of: #/^:?-+:?$/#) != nil }
                if !isDivider { table.append(cells) }
            } else if let match = trimmed.firstMatch(of: #/^([-*+]|\d+[.)])\s+(.*)$/#) {
                if items.isEmpty { close() }
                var body = String(match.2)
                var task: Bool?
                if let box = body.firstMatch(of: #/^\[([ xX])\]\s+(.*)$/#) {
                    task = box.1 != " "
                    body = String(box.2)
                }

                var marker = "•"
                if match.1.first?.isNumber == true { marker = String(match.1) }
                items.append(MarkItem(marker: marker, text: body, depth: indent / 2, task: task))
            } else if !items.isEmpty && indent > 0 {
                // A wrapped list line belongs to the item above it.
                let last = items.removeLast()
                items.append(
                    MarkItem(marker: last.marker, text: last.text + " " + trimmed, depth: last.depth, task: last.task)
                )
            } else {
                if paragraph.isEmpty { close() }
                paragraph.append(trimmed)
            }
        }

        if let code = fence { closeFence(code) }
        close()
        return blocks
    }

    /// GitHub bodies mix in HTML: keep links and images as markdown, drop layout tags.
    private static func html(_ line: String) -> String {
        line.replacingOccurrences(
            of: "<img[^>]*src=\"([^\"]+)\"[^>]*>",
            with: "[image]($1)",
            options: .regularExpression
        )
        .replacingOccurrences(
            of: "<a [^>]*href=\"([^\"]+)\"[^>]*>(.*?)</a>",
            with: "[$2]($1)",
            options: .regularExpression
        )
        .replacingOccurrences(
            of:
                "</?(details|summary|br|p|div|span|sub|sup|b|i|strong|em|picture|source|ul|ol|li|h[1-6]|kbd|hr|table|thead|tbody|tr|td|th)\\b[^>]*>",
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
    }
}
