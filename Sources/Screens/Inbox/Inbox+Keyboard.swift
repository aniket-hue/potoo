import SwiftUI

extension Inbox {
    @ViewBuilder var shortcuts: some View {
        Button("") { if !requestBusy { viewer.toggle() } }.keyboardShortcut("b")
        if !viewer && !store.tabs.isEmpty {
            let keys: [Character] = Array("123456789")
            ForEach(keys.indices, id: \.self) { index in
                Button("") { select(at: index) }.keyboardShortcut(KeyEquivalent(keys[index]), modifiers: .command)
            }
        }

        // Without an open PR, ⌘W closes the window as usual.
        if store.tab != nil, !viewer { Button("") { closeCurrent() }.keyboardShortcut("w") }
    }

    func handle(_ key: KeyPress) -> KeyPress.Result {
        let hasModifier = !key.modifiers.isDisjoint(with: [.command, .option, .control])
        let isTyping = focus != nil || NSApp.keyWindow?.firstResponder is NSTextView
        if store.showNotices || openDropdown != nil || hasModifier || isTyping { return .ignored }
        if key.characters == "f" {
            adding = true
            return .handled
        }

        guard !store.results.isEmpty else { return .ignored }
        let active = cursor ?? pointer.row
        let index = store.results.firstIndex { $0.id == active } ?? 0
        let pr = store.results[index]
        switch key.key {
        case .downArrow: cursor = store.results[min(index + 1, store.results.count - 1)].id
        case .upArrow: cursor = store.results[max(0, index - 1)].id
        case .return: open(pr)
        case "x": store.toggle(pr)
        case "r":
            if store.selected.isEmpty {
                request([pr], id: pr.id)
            } else {
                requestSelected()
            }
        default: return .ignored
        }

        return .handled
    }
}
