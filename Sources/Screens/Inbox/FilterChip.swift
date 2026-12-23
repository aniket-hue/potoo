import SwiftUI

/// One condition in the filter bar. Click the value to change it.
struct FilterChip: View {
    let item: Condition
    let edit: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: Space.xs) {
            Text(item.spec.title).foregroundStyle(Color.muted)
            Button {
                edit()
            } label: {
                Text(item.label)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.text)
                    .lineLimit(1)
                    .frame(maxWidth: 200)
                    .frame(height: Size.control)
                    .contentShape(Rectangle())
            }.help("Change value").dropdownAnchor("cond:" + item.id)
            if item.spec.local { Tag("In app", .amber) }
            Button {
                remove()
            } label: {
                Symbol("close")
                    .foregroundStyle(Color.muted)
                    .frame(width: 24, height: Size.control)
                    .contentShape(Rectangle())
            }
            .help("Remove \(item.spec.title)")
            .accessibilityLabel("Remove \(item.spec.title)")
        }
        .buttonStyle(.plain)
        .font(.label)
        .padding(.leading, Space.s + 2)
        .padding(.trailing, 2)
        .fixedSize()
        .control(fill: .high)
    }
}
