import SwiftUI

struct ConditionPicker: View {
    let existing: [Condition]
    let add: (Condition) -> Void
    @ViewState var spec: Condition.Spec?
    @ViewState private var search = ""
    @ViewState private var category = "All"
    @ViewState private var custom = ""
    @AppStorage("lastRepo") private var lastRepo = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let spec {
                SectionHeader(title: spec.title)
                ForEach(spec.options, id: \.value) { option in
                    let chosen = existing.contains { $0.id == spec.id && $0.value == option.value }
                    MenuRow(title: option.label, check: Check(chosen)) {
                        add(Condition(id: spec.id, value: option.value))
                    }
                }

                if let prompt = spec.custom {
                    HStack(spacing: Space.xs) {
                        StudioField(prompt: prompt, text: $custom) { submit(spec) }
                        Button("Apply") { submit(spec) }.buttonStyle(StudioButton(primary: true))
                    }.padding(Space.xs)
                        .onAppear {
                            if let active = existing.first(where: { $0.id == spec.id }), active.choice == nil {
                                custom = active.value
                            } else if spec.id == "repo" {
                                custom = lastRepo
                            }
                        }
                }
            } else {
                PickerSearch(prompt: "Find a condition", text: $search)
                Segmented(
                    options: ["All", "People", "Status", "Code", "Time"].map { ($0, $0) },
                    selection: $category,
                    expanded: true
                )
                .padding(Space.s)
                ThinScroll {
                    VStack(spacing: 0) {
                        if choices.isEmpty { Notice("No matching conditions") }
                        ForEach(choices) { item in
                            MenuRow(title: item.title, symbol: icon(item), hint: hint(item), tag: tag(item)) {
                                choose(item)
                            }
                        }
                    }
                    .padding(.horizontal, Space.xs)
                    .padding(.bottom, Space.xs)
                }.frame(height: min(292, max(40, CGFloat(choices.count) * Size.control + Space.xs)))
            }
        }
        .padding(edgePadding)
        .frame(width: 372, alignment: .leading)
        .dropdownChrome()
    }

    private var edgePadding: CGFloat {
        if spec == nil { return 0 }
        return Space.xs
    }

    /// The most used conditions come first, in this order.
    private var choices: [Condition.Spec] {
        let common = ["review-requested", "status", "review", "conflicts", "repo", "updated"]
        let offered = Condition.specs.filter { isOffered($0) }
        let first = common.compactMap { id in offered.first { $0.id == id } }
        let rest = offered.filter { !common.contains($0.id) }
        return first + rest
    }

    private func isOffered(_ item: Condition.Spec) -> Bool {
        let alreadyAdded = existing.contains { $0.id == item.id }
        if alreadyAdded { return false }
        if category != "All" && category != item.section { return false }
        if search.isEmpty { return true }
        let words = "\(item.title) \(item.section) \(item.id)"
        return words.localizedCaseInsensitiveContains(search)
    }

    private func hint(_ item: Condition.Spec) -> String {
        if item.local { return "" }
        return item.section
    }

    private func tag(_ item: Condition.Spec) -> String {
        if item.local { return "In app" }
        return ""
    }

    /// A condition with only fixed values starts on its first one. The others ask for a value.
    private func choose(_ item: Condition.Spec) {
        if let option = item.options.first, item.custom == nil {
            add(Condition(id: item.id, value: option.value))
        } else {
            spec = item
        }
    }

    private func icon(_ item: Condition.Spec) -> String {
        switch item.id {
        case "status": return "verified"
        case "review": return "rate-review"
        case "conflicts": return "merge-type"
        case "repo": return "folder-open"
        default: break
        }

        switch item.section {
        case "Time": return "schedule"
        case "People": return "person-add"
        case "Code": return "code"
        default: return "filter-list"
        }
    }

    private func submit(_ item: Condition.Spec) {
        let value = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { add(Condition(id: item.id, value: value)) }
    }
}
