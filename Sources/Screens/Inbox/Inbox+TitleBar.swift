import SwiftUI

extension Inbox {
    var header: some View {
        TitleBarLayout {
            HStack(spacing: Space.s) {
                Color.clear.frame(width: 60, height: 1)
                if let current = store.current, !viewer {
                    IconButton(symbol: "chevron-left", help: "Inbox  ⌘[") { select(nil) }.keyboardShortcut("[")
                    Text(current.title)
                        .font(.geist(.body, .semibold))
                        .foregroundStyle(Color.text)
                        .lineLimit(1)
                        .help(current.id + "\n" + current.title)
                }
            }

            HStack(spacing: 0) {
                if viewer {
                    SearchButton(prompt: "Jump to file in " + viewerName) { picking = true }.disabled(
                        viewerName.isEmpty
                    )
                } else if let current = store.current {
                    accessories[current.id]?.center
                } else {
                    searchField
                }
            }

            HStack(spacing: Space.xs) {
                if let current = store.current, !viewer {
                    accessories[current.id]?.trailing
                    IconButton(symbol: "open-in-new", help: "Open on GitHub") {
                        NSWorkspace.shared.open(current.url)
                    }
                }

                IconButton(symbol: "refresh", help: "Refresh  ⌘R") { reload() }.keyboardShortcut("r")
                SettingsLink { IconFace(symbol: "settings") }
                    .buttonStyle(.plain)
                    .help("Settings  ⌘,")
                    .accessibilityLabel("Settings")
                if let me = store.me {
                    AccountButton(me: me)
                }
            }
        }
        .padding(.horizontal, Space.m)
        .frame(height: 48)
        .frame(maxWidth: .infinity)
        .background { WindowDragArea().background(Color.canvas) }
        .edge(.bottom)
    }

    private var searchField: some View {
        HStack(spacing: Space.s) {
            Symbol("search").foregroundStyle(Color.muted)
            TextField(
                "",
                text: $store.search,
                prompt: Text("Search GitHub or type a qualifier").foregroundStyle(Color.muted)
            )
            .textFieldStyle(.plain)
            .foregroundStyle(Color.text)
            .focused($focus, equals: .search)
            .onSubmit {
                store.filter = Filter(text: store.search, state: store.filter.state)
                store.showNotices = false
                focus = nil
                store.reload()
            }
            .onExitCommand { focus = nil }
            KeyCap("⌘K")
        }
        .font(.label)
        .inputChrome(focused: focus == .search)
        .frame(width: Size.search)
        .contentShape(Rectangle())
        .onTapGesture { focus = .search }
        .background { Button("") { focus = .search }.keyboardShortcut("k").opacity(0).allowsHitTesting(false) }
    }
}

private struct AccountButton: View {
    let me: Account.User
    @AppStorage("settingsPage") private var settingsPage = ""
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button {
            settingsPage = "GitHub"
            openSettings()
        } label: {
            Avatar(handle: me.login, picture: me.avatar_url).frame(
                width: Size.control,
                height: Size.control
            ).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Signed in as @" + me.login)
        .accessibilityLabel("GitHub account, " + me.login)
    }
}
