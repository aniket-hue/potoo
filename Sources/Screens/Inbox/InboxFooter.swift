import SwiftUI

struct InboxFooter: View {
    let store: InboxStore

    var body: some View {
        StudioFooter {
            if !store.showNotices {
                KeyHint("F", "Add condition")
                KeyHint("⌘S", "Save filter")
                KeyHint("↵", "Open PR")
                KeyHint("X", "Select")
                KeyHint("R", "Request review")
            }

            KeyHint("⌘R", "Refresh")
            Spacer()
            if let lastSync = store.lastSync, store.error == nil {
                TimelineView(.periodic(from: lastSync, by: 10)) { _ in
                    Text(syncLabel(lastSync)).monospacedDigit()
                }
            }
        }
    }

    private func syncLabel(_ date: Date) -> String {
        if Date().timeIntervalSince(date) < 60 { return "Synced just now" }
        return "Synced \(ago(date)) ago"
    }
}
