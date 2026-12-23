import SwiftUI

/// One open PR. Its screen stays alive behind the others, so coming back never reloads it.
// ponytail: every opened tab stays in memory, so put the oldest to sleep if someone keeps dozens open.
struct PullTab: Identifiable {
    let pull: Pull
    /// The page to land on.
    var start: String
    /// Goes up on refresh, which builds the screen again.
    var version = 0
    /// Tabs opened in the background or restored at launch load on their first visit.
    var visited = false
    /// Comments and replies written here but not sent.
    var unsent: Int
    var id: String { pull.id }

    init(_ pull: Pull, start: String = "Files") {
        self.pull = pull
        self.start = start
        unsent = PendingReview.load(pull).notes.count + SavedReplies.load(pull).count
    }

    static func saved() -> [PullTab] {
        guard let data = UserDefaults.standard.data(forKey: "tabs"),
            let pulls = try? JSONDecoder().decode([Pull].self, from: data)
        else { return [] }
        return pulls.map { PullTab($0) }
    }

    static func save(_ tabs: [PullTab]) {
        if let data = try? JSONEncoder().encode(tabs.map(\.pull)) { UserDefaults.standard.set(data, forKey: "tabs") }
    }
}

struct TabStrip: View {
    let tabs: [PullTab]
    /// Nil for the inbox.
    let selected: String?
    let select: (String?) -> Void
    let close: (String) -> Void
    @Namespace private var line

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    face(active: selected == nil) {
                        Button {
                            select(nil)
                        } label: {
                            Text("Inbox")
                                .padding(.trailing, Space.xs)
                                .frame(height: Size.control)
                                .contentShape(
                                    Rectangle()
                                )
                        }
                        .help("Inbox  ⌘1")
                    }

                    ForEach(Array(tabs.enumerated()), id: \.element.id) { index, tab in
                        face(active: selected == tab.id) {
                            Button {
                                select(tab.id)
                            } label: {
                                label(tab)
                            }
                            .help(help(tab, at: index))
                            Button {
                                close(tab.id)
                            } label: {
                                Symbol("close")
                                    .frame(width: 20, height: Size.control)
                                    .contentShape(Rectangle())
                            }
                            .foregroundStyle(Color.muted)
                            .help("Close tab  ⌘W")
                            .accessibilityLabel("Close \(tab.id)")
                        }
                        .id(tab.id)
                        .transition(.opacity)
                    }
                }
                .padding(.horizontal, Space.s)
                .animation(Motion.quick, value: selected)
                .animation(Motion.quick, value: tabs.count)
            }
            .frame(height: Size.bar)
            .background(Color.rail)
            .edge(.bottom)
            .onChange(of: selected) { if let selected { proxy.scrollTo(selected) } }
        }
    }

    private func help(_ tab: PullTab, at index: Int) -> String {
        let name = tab.pull.title + "\n" + tab.id
        // ⌘1 is the inbox and ⌘9 is the last shortcut.
        if index < 8 { return name + "  ⌘\(index + 2)" }
        return name
    }

    private func weight(active: Bool) -> Font.Weight {
        if active { return .medium }
        return .regular
    }

    private func label(_ tab: PullTab) -> some View {
        HStack(spacing: 6) {
            Text(verbatim: "#\(tab.pull.number)")
                .font(.numeric)
                .foregroundStyle(Color.muted)
            Text(verbatim: tab.pull.title)
                .lineLimit(1)
                .frame(maxWidth: 180)
                .fixedSize()
            if tab.unsent > 0 {
                HStack(spacing: 3) {
                    Circle().frame(width: 6, height: 6)
                    Text("\(tab.unsent)").font(.numeric)
                }
                .foregroundStyle(Color.amber)
                .accessibilityElement()
                .accessibilityLabel("\(tab.unsent) not sent")
            }
        }
        .frame(height: Size.control)
        .contentShape(Rectangle())
    }

    private func face<Content: View>(active: Bool, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 6, content: content)
            .buttonStyle(.plain)
            .font(.geist(.label, weight(active: active)))
            .foregroundStyle(Color.label(active: active))
            .tabChrome(active: active, in: line)
            .selectedTrait(active)
    }
}
