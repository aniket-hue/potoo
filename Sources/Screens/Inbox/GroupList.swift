import SwiftUI

struct GroupList: View {
    @Binding var groups: [ReviewerGroup]
    let suggestions: [String]
    @ViewState private var editing: UUID?
    @ViewState private var removing: UUID?
    @ViewState private var input = ""

    var body: some View {
        SectionHeader(title: "Reviewer groups") {
            IconButton(symbol: "add", help: "New reviewer group", small: true) {
                let item = ReviewerGroup(name: "New group")
                groups.append(item)
                editing = item.id
                input = ""
            }
        }

        ForEach($groups) { $group in
            let open = editing == group.id
            VStack(alignment: .leading, spacing: 0) {
                ListRow(title: group.name, symbol: "group") {
                    withAnimation(Motion.quick) { if open { editing = nil } else { editing = group.id } }
                    input = ""
                } trailing: {
                    Text("\(group.members.count)")
                    Disclosure(open: open)
                }.help(group.members.sorted().joined(separator: ", "))
                if open {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        StudioField(prompt: "Group name", text: $group.name)
                        StudioField(prompt: "Add login or org/team, then ↵", text: $input) { insert($group) }
                        VStack(spacing: 0) {
                            ForEach(group.members.union(suggestions.prefix(8)).sorted(), id: \.self) { handle in
                                MemberRow(handle: handle, selected: $group.members)
                            }
                        }

                        HStack {
                            Button("Delete") { removing = group.id }.buttonStyle(StudioButton(small: true))
                            Spacer()
                            Button("Done") { withAnimation(Motion.quick) { editing = nil } }.buttonStyle(
                                StudioButton(primary: true, small: true)
                            )
                        }
                    }.padding(Space.xs)
                }
            }.control(fill: fill(open: open), stroke: stroke(open: open))
        }
        .confirmationDialog(
            "Delete this local reviewer group?",
            isPresented: Binding(
                get: { removing != nil },
                set: { if !$0 { removing = nil } }
            ),
            presenting: removing
        ) { id in
            Button("Delete group", role: .destructive) {
                editing = nil
                groups.removeAll { $0.id == id }
            }
        }
    }

    private func fill(open: Bool) -> Color {
        if open { return .surface }
        return .clear
    }

    private func stroke(open: Bool) -> Color {
        if open { return .border }
        return .clear
    }

    private func insert(_ group: Binding<ReviewerGroup>) {
        guard let value = validHandle(input) else { return }
        group.wrappedValue.members.insert(value)
        input = ""
    }
}
