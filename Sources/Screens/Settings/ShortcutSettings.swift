import SwiftUI

struct ShortcutSettings: View {
    private let groups: [(title: String, keys: [(key: String, label: String)])] = [
        (
            "Anywhere",
            [
                ("⌘K", "Search, or jump to a file, PR or command"), ("⌘B", "Switch between PRs and Viewer"),
                ("⌘R", "Refresh"), ("⌘,", "Settings"),
                ("⌘1 ⌘9", "Go to a tab, where 1 is the inbox"), ("⌘W", "Close the tab"),
            ]
        ),
        (
            "Inbox",
            [
                ("↑ ↓", "Move through pull requests"), ("↵", "Open"), ("X", "Check or uncheck"),
                ("R", "Request a review"),
                ("F", "Add a condition"), ("⌘S", "Save the filter"),
            ]
        ),
        (
            "Pull request",
            [
                ("J K", "Next and previous file"),
                ("⌥⌘↓ ⌥⌘↑", "Next and previous file, also while reading a whole file"), ("V", "Mark viewed"),
                ("C", "Comment on the line under the pointer"), ("⌘D", "Whole file"),
                ("⌘↵", "Add the comment to your review, or send the review"),
                ("⌘G", "Suggest a change, while writing a comment"), ("⌘[", "Back to the inbox"),
            ]
        ),
        ("Viewer", [("⌘O", "Open a folder"), ("⌘P", "Find a file")]),
    ]

    var body: some View {
        ForEach(groups, id: \.title) { group in
            SettingsGroup(title: group.title) {
                ForEach(group.keys, id: \.key) { item in
                    HStack {
                        Text(item.label)
                        Spacer(minLength: Space.l)
                        ForEach(item.key.split(separator: " "), id: \.self) { KeyCap(String($0)) }
                    }
                    .padding(.horizontal, Space.l)
                    .frame(minHeight: Size.header)
                    .edge(.bottom, .rowLine)
                }
            }
        }
    }
}
