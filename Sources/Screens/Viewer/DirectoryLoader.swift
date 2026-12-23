import SwiftUI

struct DirectoryLoader: View {
    let source: FileSource
    let path: String
    let tree: String?
    let recursive: Bool
    let loaded: ([Entry]) async -> Void
    @Environment(\.isEnabled) private var active
    @ViewState private var error: String?
    @ViewState private var attempt = 0

    private var loadKey: Int {
        if active { return attempt }
        return -1
    }

    var body: some View {
        Group {
            if let error {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Notice(error, .amber)
                    Button("Retry") { attempt += 1 }
                        .buttonStyle(StudioButton(small: true))
                        .padding(.leading, Space.s)
                }
            } else {
                ProgressView()
                    .controlSize(.small)
                    .padding(Space.s)
            }
        }.task(id: loadKey) {
            guard active else { return }
            error = nil
            do {
                let files = try await source.entries(path: path, tree: tree, recursive: recursive)
                try Task.checkCancellation()
                await loaded(files)
            } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
        }
    }
}
