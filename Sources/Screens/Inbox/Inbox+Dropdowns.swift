import SwiftUI

extension Inbox {
    var openDropdown: String? {
        if let requestID { return requestID }
        if adding { return "add" }
        if let editing { return "cond:" + editing.id }
        return menu
    }

    func closeDropdown() {
        guard !requestBusy else { return }
        requestID = nil
        adding = false
        editing = nil
        menu = nil
    }

    func toggleMenu(_ id: String) {
        let wasOpen = menu == id
        closeDropdown()
        if !wasOpen { menu = id }
    }

    @ViewBuilder func dropdown(_ id: String) -> some View {
        switch id {
        case "add": ConditionPicker(existing: store.filter.conditions, add: update)
        case "sort":
            OptionList(
                options: Order.allCases.map { ($0.rawValue, $0.rawValue) },
                selected: store.filter.order.rawValue
            ) {
                value in
                if let order = Order(rawValue: value) { store.filter.order = order }
                menu = nil
            }
        case "state":
            OptionList(
                options: ["open", "draft", "closed", "merged", "any"].map { (stateLabel($0), $0) },
                selected: store.filter.state
            ) { value in
                store.filter.choose(value)
                menu = nil
            }
        default:
            if let editing, id == "cond:" + editing.id {
                ConditionPicker(existing: store.filter.conditions, add: update, spec: editing.spec)
            } else {
                requestBox
            }
        }
    }

    private func update(_ condition: Condition) {
        store.update(condition)
        editing = nil
        adding = false
    }

    func requestSelected() {
        request(store.results.filter { store.selected.contains($0.id) }, id: "bulk")
    }

    func request(_ list: [Pull], id: String) {
        guard !list.isEmpty else { return }
        let wasOpen = requestID == id
        closeDropdown()
        if wasOpen { return }
        targets = list
        requestID = id
    }

    var requestBox: some View {
        RequestBox(
            pulls: targets,
            groups: $store.groups,
            suggestions: store.suggestions,
            busy: $requestBusy,
            close: closeDropdown
        ) {
            requestID = nil
            store.selected = []
            reload()
        }
    }
}
