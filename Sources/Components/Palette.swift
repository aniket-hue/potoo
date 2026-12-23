import SwiftUI

struct PaletteItem: Identifiable {
    let id: String
    let symbol: String
    let title: String
    var detail = ""
    let run: () -> Void
}

/// Search box over a keyboard-driven list: quick open and the jump menu.
struct Palette<Placeholder: View>: View {
    let prompt: String
    @Binding var text: String
    let items: [PaletteItem]
    let close: () -> Void
    @ViewBuilder let placeholder: () -> Placeholder
    @FocusState private var focused: Bool
    @ViewState private var cursor = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s) {
                Symbol("search").foregroundStyle(Color.muted)
                TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Color.muted))
                    .textFieldStyle(.plain)
                    .font(.geist(.title))
                    .focused($focused)
                    .onSubmit { if items.indices.contains(cursor) { items[cursor].run() } }
                    .onMoveCommand { direction in
                        guard !items.isEmpty else { return }
                        if direction == .up { cursor = max(0, cursor - 1) }
                        if direction == .down { cursor = min(items.count - 1, cursor + 1) }
                    }
                    .onExitCommand(perform: close)
            }.toolbarChrome(.popover)
            ScrollViewReader { reader in
                ThinScroll {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if items.isEmpty { placeholder() }
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                            MenuRow(
                                title: item.title,
                                symbol: item.symbol,
                                detail: item.detail,
                                highlighted: cursor == index,
                                action: item.run
                            )
                            .id(item.id)
                        }
                    }.padding(Space.s)
                }.onChange(of: cursor) { if items.indices.contains(cursor) { reader.scrollTo(items[cursor].id) } }
            }.frame(maxHeight: .infinity)
            HStack(spacing: Space.l) {
                KeyHint("↑↓", "Navigate")
                KeyHint("↵", "Open")
                KeyHint("esc", "Close")
                Spacer()
            }
            .padding(.horizontal, Space.l)
            .frame(height: Size.footer)
            .background(Color.lowest)
            .edge(.top)
        }
        .frame(width: 640, height: 460)
        .background(Color.popover)
        .foregroundStyle(Color.text)
        .onAppear { focused = true }
        .onChange(of: text) { cursor = 0 }
    }
}
