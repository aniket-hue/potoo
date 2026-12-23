import SwiftUI

struct MemberRow: View {
    let handle: String
    @Binding var selected: Set<String>

    private var hint: String {
        let isTeam = handle.contains("/")
        if isTeam { return "Team" }
        return ""
    }

    var body: some View {
        MenuRow(title: handle, avatar: true, hint: hint, check: Check(selected.contains(handle))) {
            if selected.contains(handle) { selected.remove(handle) } else { selected.insert(handle) }
        }
    }
}
