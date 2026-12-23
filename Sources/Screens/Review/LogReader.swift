import SwiftUI

struct LogReader: View {
    let pr: Pull
    let check: PullCheck
    let back: () -> Void
    @ViewState private var lines: [LogLine]?
    @ViewState private var cut = false
    @ViewState private var error: String?
    @Environment(\.colorScheme) private var scheme
    @AppStorage("alwaysScrollBars") private var bars = false
    /// Which error is on screen, counted from 0.
    @ViewState private var current = 0

    private func focus(in errors: [Int]) -> Int? {
        if errors.isEmpty { return nil }
        return errors[current]
    }

    var body: some View {
        let errors = (lines ?? []).filter { $0.kind == .error }.map(\.id)
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                IconButton(symbol: "chevron-left", help: "Back to checks", action: back)
                Symbol(check.symbol.name).foregroundStyle(check.symbol.tint)
                Text(verbatim: check.name)
                    .font(.geist(.body, .semibold))
                    .foregroundStyle(Color.text)
                    .lineLimit(1)
                Spacer(minLength: Space.s)
                if !errors.isEmpty {
                    Text("Error \(current + 1) of \(errors.count)")
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                    if errors.count > 1 {
                        Button("Next error") { current = (current + 1) % errors.count }.buttonStyle(StudioButton())
                    }
                }

                if let url = check.url {
                    IconButton(symbol: "open-in-new", help: "Open on GitHub") { NSWorkspace.shared.open(url) }
                }
            }.toolbarChrome()
            if cut {
                Notice(
                    "This log is long, so only the part around the first error is here. Open GitHub for all of it.",
                    .amber
                )
                .padding(.horizontal, Space.s)
                .edge(.bottom)
            }

            if let error {
                EmptyState(symbol: "cancel", title: "Couldn’t load the log", detail: error)
            } else if let lines {
                LogText(
                    lines: lines,
                    focus: focus(in: errors),
                    theme: "\(ThemeStore.shared.theme.id)-\(scheme)",
                    bars: bars
                )
            } else {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.background(Color.lowest)
            .task {
                guard let job = check.job else { return }
                do {
                    let data = try await GitHub.log(pr, job: job)
                    let parsed = await Task.detached { LogLine.parse(data) }.value
                    cut = parsed.cut
                    lines = parsed.lines
                } catch {
                    if !Task.isCancelled { self.error = error.localizedDescription }
                }
            }
    }
}
