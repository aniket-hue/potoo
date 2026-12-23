import SwiftUI

struct ReviewSettings: View {
    @AppStorage("diffLayout") private var layout = DiffLayout.saved
    @AppStorage("highlightWords") private var highlight = true
    @AppStorage("foldViewed") private var foldViewed = true
    @AppStorage("foldGenerated") private var foldGenerated = true
    @AppStorage("advanceViewed") private var advanceViewed = false
    @AppStorage("confirmApprove") private var confirmApprove = true
    @AppStorage("defaultReviewerGroup") private var defaultGroup = ""
    @AppStorage("groups") private var groupData = Data()

    private var groups: [(label: String, value: String)] {
        let saved = (try? JSONDecoder().decode([ReviewerGroup].self, from: groupData)) ?? []
        return [("Ask every time", "")] + saved.map { ("\($0.name) (\($0.members.count))", $0.id.uuidString) }
    }

    var body: some View {
        SettingsGroup(title: "Diffs") {
            SettingsRow(title: "Layout", detail: "You can still switch inside a pull request") {
                Segmented(options: DiffLayout.options, selection: $layout)
            }

            SettingsToggle("Highlight changed words", "In split diffs, marks what changed inside a line", $highlight)
                .disabled(layout == .unified)
        }

        SettingsGroup(title: "Files") {
            SettingsToggle("Fold when viewed", "Shrinks a file to its header once you mark it", $foldViewed)
            SettingsToggle("Fold generated files", "Lockfiles and build output start as a header", $foldGenerated)
            SettingsToggle("Go to the next file", "Marking a file viewed jumps to the next unread one", $advanceViewed)
        }

        SettingsGroup(title: "Decisions") {
            SettingsToggle("Ask before approving", "Merging always asks", $confirmApprove)
            SettingsRow(title: "Reviewer group", detail: "Already picked when you request a review") {
                SettingsMenu(options: groups, selection: $defaultGroup)
            }
        }
    }
}
