import SwiftUI

struct Preferences: View {
    private enum Page: String, CaseIterable {
        case general = "General", appearance = "Appearance", code = "Code", reviews = "Reviews"
        case github = "GitHub", shortcuts = "Shortcuts"

        var icon: String {
            switch self {
            case .general: return "settings"
            case .appearance: return "contrast"
            case .code: return "code"
            case .reviews: return "rate-review"
            case .github: return "key"
            case .shortcuts: return "help"
            }
        }

        var detail: String {
            switch self {
            case .general: return "What Potoo does when it opens and while it runs."
            case .appearance: return "Colors, spacing and motion."
            case .code: return "How code looks in diffs and in the file viewer."
            case .reviews: return "How you move through a pull request."
            case .github: return "The account and token Potoo uses."
            case .shortcuts: return "Everything you can do from the keyboard."
            }
        }
    }

    /// Saved, so the picture in the main window can open the GitHub page.
    @AppStorage("settingsPage") private var page = Page.general
    @AppStorage("appearance") private var appearance = "Dark"

    var body: some View {
        VStack(spacing: 0) {
            Text("Settings")
                .font(.geist(.body, .semibold))
                .foregroundStyle(Color.text)
                .padding(.leading, 80)
                .frame(maxWidth: .infinity, minHeight: Size.bar, alignment: .leading)
                .background { WindowDragArea(settings: true).background(Color.rail) }
                .edge(.bottom)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Page.allCases, id: \.self) { item in
                        ListRow(title: item.rawValue, symbol: item.icon, selected: page == item) { page = item }
                    }

                    Spacer()
                }
                .padding(Space.s)
                .frame(width: 200)
                .background(Color.rail)
                .edge(.trailing)
                ThinScroll {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            PageHeader(title: page.rawValue) { EmptyView() }
                            Text(page.detail).foregroundStyle(Color.muted)
                        }

                        switch page {
                        case .general: GeneralSettings()
                        case .appearance: AppearanceSettings()
                        case .code: CodeSettings()
                        case .reviews: ReviewSettings()
                        case .github: GitHubSettings()
                        case .shortcuts: ShortcutSettings()
                        }
                    }
                    .padding(Space.xl)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }.id(page)
            }
        }
        .font(.geist(.body))
        .foregroundStyle(Color.text)
        .tint(.studioAccent)
        .ignoresSafeArea(.container, edges: .top)
        .frame(width: 880, height: 680)
        .background(Color.canvas.ignoresSafeArea())
        // The page scrolls, and the system would draw its own bar over ours.
        .toolbarBackground(.hidden, for: .windowToolbar)
        .preferredColorScheme(theme(appearance))
    }
}
