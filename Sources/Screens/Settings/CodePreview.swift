import SwiftUI

/// Four lines of a diff, drawn with the current code settings.
struct CodePreview: View {
    private var code = CodePreferences()
    private let lines: [(number: Int, mark: String, text: String)] = [
        (41, " ", "export function approve(pr: PullRequest) {"),
        (42, "-", "  return send(pr.id, \"approve\");"),
        (
            42, "+",
            "  if (pr.author === viewer) return null; // GitHub refuses your own approval, so stop before the request"
        ),
        (43, "+", "  return send(pr.id, { event: \"APPROVE\", commit: pr.head });"),
    ]

    var body: some View {
        let style = code.style
        VStack(alignment: .leading, spacing: 0) {
            ForEach(lines.indices, id: \.self) { index in
                let line = lines[index]
                HStack(alignment: .top, spacing: 0) {
                    HStack(spacing: Space.xs) {
                        Text(line.mark).frame(width: 14)
                        if code.lineNumbers { Text("\(line.number)") }
                    }
                    .font(Font(style.font))
                    .foregroundStyle(tint(line.mark))
                    .padding(.trailing, Space.s)
                    .frame(height: style.rowHeight)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(gutterFill(line.mark))
                    Text(AttributedString(Syntax.line(line.text, style: style)))
                        .lineLimit(lineLimit)
                        .truncationMode(.tail)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Space.s)
                        .frame(maxWidth: .infinity, minHeight: style.rowHeight, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
                .background(fill(line.mark))
            }
        }
        .padding(.vertical, Space.s)
        .background(Color.lowest)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Code preview")
    }

    private var lineLimit: Int? {
        if code.wrap { return nil }
        return 1
    }

    private func tint(_ mark: String) -> Color {
        if mark == "+" { return .plusText }
        if mark == "-" { return .minusText }
        return .muted
    }

    private func fill(_ mark: String) -> Color {
        if mark == "+" { return .added }
        if mark == "-" { return .removed }
        return .clear
    }

    private func gutterFill(_ mark: String) -> Color {
        if mark == "+" { return .addedGutter }
        if mark == "-" { return .removedGutter }
        return .clear
    }
}
