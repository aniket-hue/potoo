import SwiftUI

func theme(_ value: String) -> ColorScheme? {
    if value == "Dark" { return .dark }
    if value == "Light" { return .light }
    return nil
}

struct FileSearch: View {
    @Binding var text: String
    var focus: FocusState<Bool>.Binding
    var quickOpen: (() -> Void)?
    @Environment(\.isEnabled) private var enabled

    private var shortcut: KeyboardShortcut? {
        if enabled { return KeyboardShortcut("p") }
        return nil
    }

    var body: some View {
        HStack(spacing: Space.s) {
            Button {
                if let quickOpen { quickOpen() } else { focus.wrappedValue = true }
            } label: {
                Symbol("search")
            }
            .keyboardShortcut(shortcut)
            .buttonStyle(.plain)
            .foregroundStyle(Color.muted)
            .help("Find file  ⌘P")
            TextField("", text: $text, prompt: Text("Find file").foregroundStyle(Color.muted))
                .textFieldStyle(.plain)
                .foregroundStyle(Color.text)
                .focused(focus)
                .onExitCommand { focus.wrappedValue = false }
            if text.isEmpty {
                KeyCap("⌘P")
            } else {
                Button {
                    text = ""
                } label: {
                    Symbol("close")
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.muted)
                .accessibilityLabel("Clear")
            }
        }
        .font(.label)
        .inputChrome(focused: focus.wrappedValue)
    }
}
