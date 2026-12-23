import SwiftUI

struct CheckList: View {
    let pr: Pull
    let checks: [PullCheck]?
    let error: String?
    let open: (PullCheck) -> Void
    /// Called once GitHub has accepted a new run.
    let restarted: () -> Void
    @ViewState private var busy = ""
    @ViewState private var failure: String?

    private func label(_ id: String, _ title: String) -> String {
        if busy == id { return "Starting…" }
        return title
    }

    private func divider(under check: PullCheck) -> Color {
        if check.id == checks?.last?.id { return .clear }
        return .rowLine
    }

    var body: some View {
        let failed = (checks ?? []).filter { $0.state == .failed && $0.run != nil }
        PageHeader(title: "Checks", detail: checks.map { "\($0.count)" } ?? "") {
            if failed.count > 1 {
                Button(label("all", "Run all failed again")) {
                    start("all") {
                        for run in Set(failed.compactMap(\.run)) { try await GitHub.rerunFailed(pr, run: run) }
                    }
                }
                .buttonStyle(StudioButton())
                .disabled(!busy.isEmpty)
            }
        }

        if let message = failure ?? error { Notice(message, .coral) }
        if let checks {
            if checks.isEmpty {
                Text("No checks ran on this commit.")
                    .font(.label)
                    .foregroundStyle(Color.muted)
            } else {
                VStack(spacing: 0) {
                    ForEach(checks) { row($0).edge(.bottom, divider(under: $0)) }
                }.card()
            }
        } else if error == nil {
            ProgressView().controlSize(.small)
        }
    }

    private func row(_ check: PullCheck) -> some View {
        HStack(spacing: Space.m) {
            Symbol(check.symbol.name).foregroundStyle(check.symbol.tint)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    Text(verbatim: check.name)
                        .font(.geist(.body, .medium))
                        .foregroundStyle(Color.text)
                        .lineLimit(1)
                    if check.required { Tag("Required") }
                }

                if !check.detail.isEmpty {
                    Text(verbatim: check.detail)
                        .font(.numeric)
                        .foregroundStyle(Color.muted)
                        .lineLimit(1)
                }
            }.help(check.name)
            Spacer(minLength: Space.s)
            if let job = check.job, check.state == .failed {
                Button(label(check.id, "Run again")) { start(check.id) { try await GitHub.rerun(pr, job: job) } }
                    .buttonStyle(StudioButton(small: true))
                    .disabled(!busy.isEmpty)
            }

            if check.job != nil, check.state == .failed || check.state == .passed {
                Button("Log") { open(check) }.buttonStyle(StudioButton(small: true))
            }

            if let url = check.url {
                IconButton(symbol: "open-in-new", help: "Open in browser", small: true) { NSWorkspace.shared.open(url) }
            }
        }
        .padding(.horizontal, Space.m)
        .frame(height: 56)
    }

    private func start(_ id: String, _ action: @escaping () async throws -> Void) {
        busy = id
        failure = nil
        Task {
            do { try await action() } catch { failure = error.localizedDescription }
            restarted()
            busy = ""
        }
    }
}
