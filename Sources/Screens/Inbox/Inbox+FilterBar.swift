import SwiftUI

extension Inbox {
    private var nameOrPrompt: String {
        if store.filter.name.isEmpty { return "Name this filter" }
        return store.filter.name
    }

    var editor: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.s) {
                // The hidden text sizes the field to its own content.
                Text(nameOrPrompt)
                    .font(.pageHeading)
                    .lineLimit(1)
                    .opacity(0)
                    .padding(.trailing, Space.xs)
                    .overlay(alignment: .leading) {
                        TextField(
                            "",
                            text: $store.filter.name,
                            prompt: Text("Name this filter").foregroundStyle(Color.muted)
                        )
                        .font(.pageHeading)
                        .foregroundStyle(Color.text)
                        .textFieldStyle(.plain)
                        .focused($focus, equals: .name)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                Text("\(store.total)")
                    .font(.numeric)
                    .foregroundStyle(Color.muted)
                if store.loading { ProgressView().controlSize(.mini) }
                Spacer(minLength: Space.s)
                Button {
                    toggleMenu("sort")
                } label: {
                    MenuFace(label: "Sort", value: store.filter.order.rawValue)
                }
                .buttonStyle(.plain)
                .fixedSize().dropdownAnchor("sort")
                Button("Save filter") { save() }
                    .keyboardShortcut("s")
                    .buttonStyle(StudioButton(primary: true))
                    .disabled(store.filter.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            Wrap(spacing: 6) {
                Button {
                    toggleMenu("state")
                } label: {
                    MenuFace(value: stateLabel(store.filter.state))
                }
                .buttonStyle(.plain)
                .fixedSize().dropdownAnchor("state")
                ForEach(store.filter.conditions) { item in
                    FilterChip(
                        item: item,
                        edit: {
                            closeDropdown()
                            editing = item
                        },
                        remove: { store.filter.conditions.removeAll { $0.id == item.id } }
                    )
                }

                Button {
                    closeDropdown()
                    adding = true
                } label: {
                    HStack(spacing: Space.xs) {
                        Symbol("add")
                        Text("Add condition").font(.geist(.label, .medium))
                    }
                    .foregroundStyle(Color.link)
                    .padding(.horizontal, Space.s)
                    .frame(height: Size.control)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain).dropdownAnchor("add")
            }

            VStack(alignment: .leading, spacing: 6) {
                clause("GitHub query", "is:pr " + store.query, .soft)
                if !store.filter.local.isEmpty {
                    clause("Checked here", store.filter.local.map(\.clause).joined(separator: " · "), .amber)
                        .help("GitHub search can't do these, so Potoo checks each PR after the search.")
                }
            }
        }
        .padding(.horizontal, Space.l)
        .padding(.top, Space.m)
        .padding(.bottom, Space.m)
        .edge(.bottom)
    }

    private func clause(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack(spacing: Space.s) {
            Text(label)
                .font(.geist(.caption))
                .foregroundStyle(Color.muted)
            Text(value)
                .font(.metadata)
                .foregroundStyle(color)
                .lineLimit(1)
                .textSelection(.enabled)
        }
    }

    private func save() {
        store.saveFilter()
        focus = nil
    }

    func stateLabel(_ state: String) -> String {
        switch state {
        case "draft": return "Draft pull requests"
        case "closed": return "Closed pull requests"
        case "merged": return "Merged pull requests"
        case "any": return "Any state"
        default: return "Open pull requests"
        }
    }
}
