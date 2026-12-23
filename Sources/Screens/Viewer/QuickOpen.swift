import SwiftUI

struct QuickOpen<Loader: View>: View {
    let index: FileIndex?
    let loader: Loader
    let open: (Entry) -> Void
    @AppStorage("showFolders") private var showFolders = true
    @Environment(\.dismiss) private var dismiss
    @ViewState private var term = ""
    @ViewState private var matched: String?
    @ViewState private var results: [PaletteItem] = []

    private var ready: Bool { matched == term }

    private var items: [PaletteItem] {
        if ready { return results }
        return []
    }

    /// Nil until the index is in, so the first search starts then.
    private var searchKey: String? {
        if index == nil { return nil }
        return term
    }

    var body: some View {
        Palette(prompt: "Find a file by name or path", text: $term, items: items, close: { dismiss() }) {
            if index == nil {
                loader
            } else if !ready {
                ProgressView()
                    .controlSize(.small)
                    .padding(Space.s)
            } else {
                Notice("No matching files")
            }
        }
        .task(id: searchKey) {
            guard let index else { return }
            let query = term
            let files = await index.search(query)
            guard !Task.isCancelled else { return }
            // Nobody scrolls past 300 matches; typing more is faster than building every row.
            results = files.prefix(300).map { file in
                PaletteItem(
                    id: file.path,
                    symbol: fileSymbol(file.path),
                    title: (file.path as NSString).lastPathComponent,
                    detail: folderDetail(file.path, shown: showFolders)
                ) { open(file) }
            }

            matched = query
        }
    }
}
