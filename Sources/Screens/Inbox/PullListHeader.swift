import SwiftUI

struct PullListHeader: View {
    let store: InboxStore
    let requestSelected: () -> Void

    private var allSelected: Binding<Bool> {
        Binding(
            get: { !store.results.isEmpty && store.selected.count == store.results.count },
            set: { isOn in
                if isOn {
                    store.selected = Set(store.results.map(\.id))
                } else {
                    store.selected = []
                }
            }
        )
    }

    private var tableHeaderFill: Color {
        if store.selected.isEmpty { return .canvas }
        return .surface
    }

    var body: some View {
        // Header and bulk bar share the leading checkbox and height, so rows don't jump on select.
        HStack(spacing: Space.m) {
            SelectBox(label: "Select all pull requests", mixed: !store.selected.isEmpty, isOn: allSelected)
            if store.selected.isEmpty {
                Text("CI").frame(width: PullRow.Column.ci)
                Text("Pull request").frame(maxWidth: .infinity, alignment: .leading)
                Text("Review").frame(width: PullRow.Column.review, alignment: .leading)
                Text("Size").frame(width: PullRow.Column.size, alignment: .trailing)
                Text("Notes").frame(width: PullRow.Column.notes, alignment: .trailing)
                Text("Updated").frame(width: PullRow.Column.updated, alignment: .trailing)
                Color.clear.frame(width: Size.control, height: 1)
            } else {
                Text("\(store.selected.count) selected")
                    .font(.geist(.label, .medium))
                    .foregroundStyle(Color.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Clear") { store.selected = [] }.buttonStyle(StudioButton(small: true))
                Button("Request review") { requestSelected() }
                    .buttonStyle(StudioButton(primary: true, small: true)).dropdownAnchor("bulk")
            }
        }
        .font(.geist(.caption, .medium))
        .foregroundStyle(Color.muted)
        .padding(.horizontal, Space.l)
        .frame(height: 36)
        .background(tableHeaderFill)
        .edge(.bottom)
    }
}
