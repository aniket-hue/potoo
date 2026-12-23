import SwiftUI

struct GeneralSettings: View {
    @AppStorage("startFilter") private var start = "My PRs"
    @AppStorage("refreshMinutes") private var refreshMinutes = 0
    @AppStorage("dockBadge") private var dockBadge = false
    @AppStorage("showFolders") private var showFolders = true
    @ViewState private var clearing = false
    @ViewState private var resetting = false
    @ViewState private var remembered = 0

    private static let settingKeys = [
        "startFilter", "refreshMinutes", "dockBadge", "showFolders", "appearance",
        "compactRows", "showFooter",
        "alwaysScrollBars", "reduceMotion", "codeFont", "fontSize", "lineHeight", "lineNumbers",
        "wrapLines",
        "split", "diffLayout", "highlightWords", "foldViewed", "foldGenerated", "advanceViewed",
        "confirmApprove", "defaultReviewerGroup",
        "inboxSidebarWidth", "reviewSidebarWidth", "viewerSidebarWidth",
    ]

    private var history: [String] {
        let prefixes = ["viewed.", "seen.", "reviewed.", "left."]
        return UserDefaults.standard.dictionaryRepresentation().keys.filter { key in
            prefixes.contains { key.hasPrefix($0) }
        }
    }

    private var historyDetail: String {
        if remembered == 0 { return "Nothing saved on this Mac yet" }
        return "Viewed files, last seen commits and where you stopped, kept only on this Mac"
    }

    private var startOptions: [(label: String, value: String)] {
        let filters = Filter.presets + Filter.load()
        return filters.map { (label: title($0), value: $0.key) }
    }

    private func title(_ filter: Filter) -> String {
        if filter.name.isEmpty { return "Untitled filter" }
        return filter.name
    }

    var body: some View {
        SettingsGroup(title: "Inbox") {
            SettingsRow(title: "Open first", detail: "The list Potoo shows when it starts") {
                SettingsMenu(options: startOptions, selection: $start)
            }

            SettingsRow(title: "Refresh by itself", detail: "Waits while you have rows checked or a menu open") {
                SettingsMenu(
                    options: [("Never", 0), ("Every 2 minutes", 2), ("Every 5 minutes", 5), ("Every 15 minutes", 15)],
                    selection: $refreshMinutes
                )
            }

            SettingsToggle("Count on the Dock icon", "How many pull requests wait for your review", $dockBadge)
        }

        SettingsGroup(title: "Files") {
            SettingsToggle("Show folders in file search", "The path below each file name", $showFolders)
        }

        resetGroup

        SettingsGroup(title: "Credits") {
            SettingsRow(title: "Icons", detail: "Solar by 480 Design, CC BY 4.0, converted to PNG") {
                Link("Source", destination: URL(string: "https://github.com/480-Design/Solar-Icon-Set")!).buttonStyle(
                    StudioButton()
                )
            }
        }
    }

    private func reset(_ keys: [String]) {
        for key in keys { UserDefaults.standard.removeObject(forKey: key) }
    }

    private var resetGroup: some View {
        SettingsGroup(title: "Reset") {
            SettingsRow(title: "Review history", detail: historyDetail) {
                Button("Clear") { clearing = true }
                    .buttonStyle(StudioButton())
                    .disabled(remembered == 0)
                    .alert("Clear the review history?", isPresented: $clearing) {
                        Button("Cancel", role: .cancel) {}
                        Button("Clear", role: .destructive) {
                            reset(history)
                            remembered = 0
                        }
                    } message: {
                        Text("Every file goes back to not viewed. Nothing changes on GitHub.")
                    }
            }

            SettingsRow(title: "Sidebar widths", detail: "Inbox, Review and Viewer") {
                Button("Reset") { reset(["inboxSidebarWidth", "reviewSidebarWidth", "viewerSidebarWidth"]) }
                    .buttonStyle(StudioButton())
            }

            SettingsRow(title: "All settings", detail: "Keeps your token, filters, groups and repositories") {
                Button("Reset") { resetting = true }.buttonStyle(StudioButton())
                    .alert("Put every setting back to its default?", isPresented: $resetting) {
                        Button("Cancel", role: .cancel) {}
                        Button("Reset", role: .destructive) {
                            reset(Self.settingKeys)
                            ThemeStore.shared.theme = .fallback
                        }
                    }
            }
        }.onAppear { remembered = history.count }
    }
}
