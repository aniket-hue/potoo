import SwiftUI

struct Browser: View {
    let source: FileSource
    let selected: String?
    @Binding var filter: String
    var picker: Binding<Bool> = .constant(false)
    @AppStorage("showFolders") private var showFolders = true
    let open: (String, Entry) -> Void
    @ViewState private var expanded = Set<String>()
    @ViewState private var cache: [String: [Entry]] = [:]
    @ViewState private var index: FileIndex?
    @ViewState private var matches: [Entry] = []
    @ViewState private var matched = ""
    @Environment(\.isEnabled) private var active

    private var searchKey: String {
        if active && index != nil { return filter }
        return ""
    }

    var body: some View {
        ScrollViewReader { reader in
            ThinScroll {
                LazyVStack(alignment: .leading, spacing: 1) {
                    if filter.isEmpty {
                        folder("", tree: nil, depth: 0)
                    } else if index == nil {
                        if !picker.wrappedValue { loadIndex }
                    } else if matched == filter {
                        if matches.isEmpty { Notice("No matching files") }
                        ForEach(matches, id: \.path) { entry in
                            MenuRow(
                                title: (entry.path as NSString).lastPathComponent,
                                symbol: fileSymbol(entry.path),
                                detail: folderDetail(entry.path, shown: showFolders),
                                highlighted: selected == entry.path
                            ) { open(entry.path, entry) }
                            .help(entry.path)
                        }
                    } else {
                        ProgressView()
                            .controlSize(.small)
                            .padding(Space.s)
                    }
                }
                .padding(.horizontal, Space.s)
                .padding(.bottom, Space.s)
            }.onChange(of: selected) { if let selected { reader.scrollTo(selected) } }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .sheet(isPresented: picker) {
                QuickOpen(index: index, loader: loadIndex) { item in
                    picker.wrappedValue = false
                    open(item.path, item)
                }
            }
            .task(id: searchKey) {
                guard active, let index, !filter.isEmpty, matched != filter else { return }
                let term = filter
                let found = await index.search(term)
                guard !Task.isCancelled else { return }
                matches = found
                matched = term
            }
    }

    private var loadIndex: some View {
        DirectoryLoader(source: source, path: "", tree: nil, recursive: true) { entries in
            let built = await FileIndex(entries)
            if !Task.isCancelled { index = built }
        }
    }

    // Erase the recursive folder type, keeping each expanded directory lazy.
    private func folder(_ path: String, tree: String?, depth: Int) -> AnyView {
        AnyView(contents(path, tree: tree, depth: depth))
    }

    @ViewBuilder private func contents(_ path: String, tree: String?, depth: Int) -> some View {
        if let entries = cache[path] {
            if entries.isEmpty {
                Notice("Empty folder").padding(.leading, CGFloat(min(depth, 8)) * Space.m)
            }

            ForEach(entries, id: \.path) { entry in
                let file = childPath(entry.path, in: path)
                row(entry, path: file, depth: depth).id(file)
                if entry.type == "tree" && expanded.contains(file) {
                    folder(file, tree: entry.sha, depth: depth + 1)
                }
            }
        } else {
            DirectoryLoader(source: source, path: path, tree: tree, recursive: false) { cache[path] = $0 }
                .id(path)
        }
    }

    private func childPath(_ name: String, in folder: String) -> String {
        if folder.isEmpty { return name }
        return folder + "/" + name
    }

    private func row(_ entry: Entry, path: String, depth: Int) -> some View {
        let directory = entry.type == "tree"
        let open = expanded.contains(path)
        var symbol = fileSymbol(path)
        if directory { symbol = folderSymbol(open: open) }
        return ListRow(
            title: entry.path,
            symbol: symbol,
            indent: CGFloat(min(depth, 8)) * Space.m,
            selected: selected == path
        ) {
            if directory {
                withAnimation(Motion.quick) {
                    if !expanded.insert(path).inserted { expanded.remove(path) }
                }
            } else {
                self.open(path, entry)
            }
        } trailing: {
            if directory { Disclosure(open: open) }
        }
        .disabled(entry.type == "commit")
        .help(path)
    }
}
