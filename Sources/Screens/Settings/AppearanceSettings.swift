import SwiftUI

struct AppearanceSettings: View {
    @AppStorage("appearance") private var appearance = "Dark"
    @AppStorage("compactRows") private var compact = false
    @AppStorage("showFooter") private var showFooter = true
    @AppStorage("alwaysScrollBars") private var alwaysScrollBars = false
    @AppStorage("reduceMotion") private var reduceMotion = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        SettingsGroup(title: "Theme") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.l), count: 3), spacing: Space.m) {
                ForEach(Theme.all) { ThemeCard(theme: $0, dark: scheme == .dark) }
            }
            .padding(Space.l)
            .edge(.bottom, .rowLine)
            SettingsRow(title: "Mode", detail: "System follows your Mac") {
                Segmented(options: ["Dark", "Light", "System"].map { ($0, $0) }, selection: $appearance)
            }
        }

        SettingsGroup(title: "Layout") {
            SettingsRow(title: "Row spacing", detail: "Pull requests and file lists") {
                Segmented(options: [("Standard", false), ("Compact", true)], selection: $compact)
            }

            SettingsRow(title: "Scroll bars", detail: "Always gives them their own strip beside the content") {
                Segmented(options: [("While scrolling", false), ("Always", true)], selection: $alwaysScrollBars)
            }

            SettingsToggle(
                "Status bar",
                "Shortcuts at the bottom of the window. Viewer always shows it, for branches",
                $showFooter
            )
            SettingsToggle(
                "Reduce motion",
                "Turns off animations in Potoo. Your Mac's own setting also does this",
                $reduceMotion
            )
        }
    }
}
