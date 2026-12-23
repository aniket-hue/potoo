import SwiftUI

/// The list over the repository menu in the bottom bar.
struct RepositoryChoices: View {
    let repos: [Repository]
    let current: String?
    let select: (Repository) -> Void
    let remove: (Repository) -> Void
    let open: () -> Void
    @ViewState private var search = ""

    private var matches: [Repository] {
        if search.isEmpty { return repos }
        return repos.filter { $0.id.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PickerSearch(prompt: "Find repository", text: $search)
            ThinScroll {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if matches.isEmpty { Notice("No matching repositories") }
                    ForEach(matches) { item in
                        MenuRow(
                            title: item.name,
                            detail: (item.id as NSString).abbreviatingWithTildeInPath,
                            check: Check(item.id == current)
                        ) {
                            select(item)
                        }
                        .help(item.id)
                        .contextMenu {
                            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.root]) }
                            Button("Remove from Viewer") { remove(item) }
                        }
                    }
                }.padding(Space.xs)
            }.frame(height: min(CGFloat(max(matches.count, 1)) * Size.tall + Space.s, 344))
            MenuRow(title: "Open folder…", symbol: "add", hint: "⌘O", action: open)
                .padding(Space.xs)
                .edge(.top)
        }
        .foregroundStyle(Color.text)
        .frame(width: 460)
        .dropdownChrome()
    }
}
