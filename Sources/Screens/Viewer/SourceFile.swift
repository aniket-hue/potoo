import SwiftUI

struct SourceFile: View {
    let source: FileSource
    let path: String
    let sha: String?
    let size: Int?
    let cache: PreviewCache
    var breadcrumb = false
    private var code = CodePreferences()
    @AppStorage("alwaysScrollBars") private var alwaysScrollBars = false
    @Environment(\.isEnabled) private var active
    @ViewState private var styled: NSAttributedString?
    @ViewState private var error: String?
    @ViewState private var rendered = ""
    @ViewState private var lineCount = 0

    private var key: String { "\(code.style.key)-\(sha ?? path)" }

    private var loadKey: String {
        if active { return key }
        return ""
    }

    var body: some View {
        Group {
            if let styled {
                VStack(spacing: 0) {
                    if breadcrumb {
                        HStack(spacing: Space.m) {
                            PathLabel(path: path).textSelection(.enabled)
                            Spacer(minLength: Space.m)
                            Text("\(lineCount) lines")
                                .font(.numeric)
                                .foregroundStyle(Color.muted)
                                .fixedSize()
                        }
                        .padding(.horizontal, Space.l)
                        .frame(height: 36)
                        .edge(.bottom)
                    }

                    CodeView(
                        styled: styled,
                        numbers: code.lineNumbers,
                        wrap: code.wrap,
                        size: code.size,
                        bars: alwaysScrollBars
                    )
                    .equatable()
                }
            } else if let error {
                EmptyState(symbol: "description", title: "No preview", detail: error)
            } else {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: loadKey) {
            let requested = key
            guard active, rendered != requested else { return }
            error = nil
            if case .github = source, let size, size > 2_000_000 {
                error = "Files over 2 MB are skipped."
                return
            }

            do {
                let value = try await source.preview(path: path, sha: sha, style: code.style, cache: cache)
                try Task.checkCancellation()
                lineCount = countLines(value.string)
                styled = value
                rendered = requested
            } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
        }
    }

    private func countLines(_ text: String) -> Int {
        var count = 0
        for byte in text.utf8 where byte == 10 { count += 1 }
        // The last line may not end in a newline.
        if !text.hasSuffix("\n") { count += 1 }
        return count
    }
}
