import SwiftUI

// The command line SDK ships the State wrapper without the SwiftUI macro plugin.
typealias ViewState<Value> = State<Value>

@main
struct ReviewApp: App {
    var body: some Scene {
        Window("Potoo", id: "review") {
            Inbox().frame(minWidth: 1080, minHeight: 540)
        }
        .defaultSize(width: 1360, height: 860)
        .windowStyle(.hiddenTitleBar)
        Settings { Preferences() }
            .windowStyle(.hiddenTitleBar)
            .windowResizability(.contentSize)
    }
}
