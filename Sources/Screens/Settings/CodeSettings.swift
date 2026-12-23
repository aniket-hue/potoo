import SwiftUI

struct CodeSettings: View {
    private var code = CodePreferences()

    // Only fonts this Mac has, so a choice never falls back to another font.
    private static let fonts: [(label: String, value: String)] = [
        ("DM Mono", "DMMono-Regular"), ("System Mono", "System Mono"), ("Menlo", "Menlo"), ("Monaco", "Monaco"),
        ("Courier", "Courier"),
        ("JetBrains Mono", "JetBrainsMono-Regular"), ("Fira Code", "FiraCode-Regular"),
        ("Cascadia Code", "CascadiaCode-Regular"),
        ("Source Code Pro", "SourceCodePro-Regular"), ("IBM Plex Mono", "IBMPlexMono"), ("Hack", "Hack-Regular"),
    ].filter { $0.1 == "System Mono" || NSFont(name: $0.1, size: 14) != nil }

    var body: some View {
        SettingsGroup(title: "Preview") { CodePreview() }
        SettingsGroup(title: "Text") {
            SettingsRow(title: "Font", detail: "Coding fonts installed on this Mac") {
                SettingsMenu(options: Self.fonts, selection: code.$family)
            }

            SettingsRow(title: "Size") {
                SettingsMenu(options: (10...24).map { ("\($0) pt", $0) }, selection: code.$size)
            }

            SettingsRow(title: "Line height") {
                Segmented(options: [("Tight", 1.4), ("Normal", 1.6), ("Relaxed", 1.8)], selection: code.$spacing)
            }
        }

        SettingsGroup(title: "Lines") {
            SettingsToggle("Line numbers", "In diffs and the file viewer", code.$lineNumbers)
            SettingsToggle("Wrap long lines", "Break lines at the edge instead of scrolling sideways", code.$wrap)
        }
    }
}
