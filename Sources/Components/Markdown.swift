import SwiftUI

/// GitHub markdown drawn block by block: enough for PR descriptions and comments.
/// ponytail: no nested lists inside quotes or HTML tables; add when real comments need them.
struct Markdown: View {
    let source: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            ForEach(Array(MarkBlock.parse(source).enumerated()), id: \.offset) { _, block in
                view(block)
            }
        }
        .font(.geist(.body))
        .foregroundStyle(Color.soft)
        .lineSpacing(4)
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func view(_ block: MarkBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            Text(Self.inline(text)).font(headingFont(level))
                .foregroundStyle(Color.text)
                .padding(.top, headingSpace(level))
        case .paragraph(let text):
            Text(Self.inline(text))
        case .quote(let text):
            HStack(spacing: 10) {
                Color.border.frame(width: 2)
                Text(Self.inline(text)).foregroundStyle(Color.muted)
            }.fixedSize(horizontal: false, vertical: true)
        case .code(let text):
            ThinScroll(axis: .horizontal) {
                Text(verbatim: text)
                    .font(.metadata)
                    .foregroundStyle(Color.text)
                    .padding(12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .control(fill: .lowest)
        case .suggestion(let text):
            suggestionCard(text)
        case .list(let items):
            list(items)
        case .table(let rows):
            table(rows)
        case .rule:
            Color.border.frame(height: 1)
        }
    }

    private func suggestionCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Suggested change")
                .font(.geist(.caption, .medium))
                .foregroundStyle(Color.muted)
                .padding(.horizontal, Space.m)
                .frame(maxWidth: .infinity, minHeight: Size.small, alignment: .leading)
                .edge(.bottom)
            ThinScroll(axis: .horizontal) {
                Text(verbatim: suggestionText(text))
                    .font(.metadata)
                    .foregroundStyle(Color.label(active: !text.isEmpty))
                    .padding(Space.m)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.added)
        }.card(.surface)
    }

    private func list(_ items: [MarkItem]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let done = item.task {
                        CheckBox(check: Check(done)).alignmentGuide(.firstTextBaseline) { $0.height - 4 }
                    } else {
                        Text(item.marker)
                            .foregroundStyle(Color.muted)
                            .frame(minWidth: 12, alignment: .trailing)
                    }

                    Text(Self.inline(item.text))
                }.padding(.leading, CGFloat(item.depth) * 18)
            }
        }
    }

    private func table(_ rows: [[String]]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 7) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text(Self.inline(cell))
                            .fontWeight(cellWeight(row: index))
                            .foregroundStyle(cellColor(row: index))
                    }
                }

                if index == 0 { Color.border.frame(height: 1).gridCellUnsizedAxes(.horizontal) }
            }
        }
        .padding(12)
        .control(fill: .surface)
    }

    private func headingFont(_ level: Int) -> Font {
        if level <= 2 { return .subheading }
        return .geist(.body, .semibold)
    }

    private func headingSpace(_ level: Int) -> CGFloat {
        if level <= 2 { return 6 }
        return 2
    }

    private func suggestionText(_ code: String) -> String {
        if code.isEmpty { return "Remove these lines" }
        return code
    }

    // The first row of a table is its header.
    private func cellWeight(row: Int) -> Font.Weight {
        if row == 0 { return .semibold }
        return .regular
    }

    private func cellColor(row: Int) -> Color {
        if row == 0 { return .text }
        return .soft
    }

    /// Bold, italics, links and `code` inside one block.
    static func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        var out = (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
        for run in out.runs {
            if run.inlinePresentationIntent?.contains(.code) == true {
                out[run.range].font = Font.metadata
                out[run.range].backgroundColor = Color.high
                out[run.range].foregroundColor = Color.text
            }

            // Other people write this text, so a link may only open a web page or an email.
            if let link = run.link {
                if ["http", "https", "mailto"].contains(link.scheme?.lowercased()) {
                    out[run.range].foregroundColor = Color.link
                } else {
                    out[run.range].link = nil
                }
            }
        }

        return out
    }
}
