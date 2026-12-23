import SwiftUI

struct Theme: Identifiable {
    let id: String
    let dark: Scheme
    let light: Scheme

    static let fallback = all[0]
    static func named(_ id: String) -> Theme { all.first { $0.id == id } ?? fallback }

    static let all = [
        Theme(
            id: "Tokyo Night",
            dark: Scheme(
                base: 0x1A1B26,
                text: 0xD0D8F8,
                accent: 0x7AA2F7,
                onAccent: 0x16161E,
                green: 0x9ECE6A,
                red: 0xF7768E,
                yellow: 0xE0AF68,
                cyan: 0x7DCFFF,
                purple: 0xBB9AF7,
                orange: 0xFF9E64,
                dark: true
            ),
            light: Scheme(
                base: 0xE9EAF0,
                text: 0x2B3150,
                accent: 0x2259B0,
                onAccent: 0xFFFFFF,
                green: 0x45602A,
                red: 0xAD2B4B,
                yellow: 0x755419,
                cyan: 0x006380,
                purple: 0x7040B5,
                orange: 0x8F4A20,
                dark: false
            )
        ),
        Theme(
            id: "Cobalt Black",
            dark: Scheme(
                base: 0x07090F,
                text: 0xE6ECF8,
                accent: 0x5291FF,
                onAccent: 0x04060B,
                green: 0x56D39B,
                red: 0xFF6B81,
                yellow: 0xFFC857,
                cyan: 0x5CD2FF,
                purple: 0xB69CFF,
                orange: 0xFF9D5C,
                dark: true
            ),
            light: Scheme(
                base: 0xF3F6FC,
                text: 0x0E1830,
                accent: 0x0047AB,
                onAccent: 0xFFFFFF,
                green: 0x0B6B43,
                red: 0xB3203B,
                yellow: 0x7A5300,
                cyan: 0x006787,
                purple: 0x6438B8,
                orange: 0x984208,
                dark: false
            )
        ),
        Theme(
            id: "Ember",
            dark: Scheme(
                base: 0x161312,
                text: 0xF1E8E4,
                accent: 0xFF7A36,
                onAccent: 0x1C0F08,
                green: 0x5FDCA6,
                red: 0xFF9A92,
                yellow: 0xFFC640,
                cyan: 0xA4C9FF,
                purple: 0xD3BFFF,
                orange: 0xFFB599,
                dark: true
            ),
            light: Scheme(
                base: 0xF8F4F1,
                text: 0x2A1E19,
                accent: 0xA84310,
                onAccent: 0xFFFFFF,
                green: 0x0A6B3F,
                red: 0xB3261E,
                yellow: 0x7A5200,
                cyan: 0x235AB8,
                purple: 0x7A35A0,
                orange: 0x994510,
                dark: false
            )
        ),
        Theme(
            id: "Catppuccin",
            dark: Scheme(
                base: 0x1E1E2E,
                text: 0xCDD6F4,
                accent: 0x89B4FA,
                onAccent: 0x11111B,
                green: 0xA6E3A1,
                red: 0xF38BA8,
                yellow: 0xF9E2AF,
                cyan: 0x89DCEB,
                purple: 0xCBA6F7,
                orange: 0xFAB387,
                dark: true
            ),
            light: Scheme(
                base: 0xEFF1F5,
                text: 0x363950,
                accent: 0x1A56D6,
                onAccent: 0xFFFFFF,
                green: 0x2B6B1E,
                red: 0xB30D32,
                yellow: 0x7D5206,
                cyan: 0x04637F,
                purple: 0x7A30DD,
                orange: 0xA03F06,
                dark: false
            )
        ),
        Theme(
            id: "GitHub",
            dark: Scheme(
                base: 0x0D1117,
                text: 0xE6EDF3,
                accent: 0x58A6FF,
                onAccent: 0x0D1117,
                green: 0x3FB950,
                red: 0xFF7B72,
                yellow: 0xD29922,
                cyan: 0x79C0FF,
                purple: 0xD2A8FF,
                orange: 0xFFA657,
                dark: true
            ),
            light: Scheme(
                base: 0xFFFFFF,
                text: 0x1F2328,
                accent: 0x0860CA,
                onAccent: 0xFFFFFF,
                green: 0x116329,
                red: 0xB3202A,
                yellow: 0x7D5200,
                cyan: 0x0550AE,
                purple: 0x7A45D0,
                orange: 0x953800,
                dark: false
            )
        ),
        Theme(
            id: "Rosé Pine",
            dark: Scheme(
                base: 0x191724,
                text: 0xE0DEF4,
                accent: 0xC4A7E7,
                onAccent: 0x191724,
                green: 0x95D1A8,
                red: 0xEB6F92,
                yellow: 0xF6C177,
                cyan: 0x9CCFD8,
                purple: 0xC4A7E7,
                orange: 0xEBBCBA,
                dark: true
            ),
            light: Scheme(
                base: 0xFAF4ED,
                text: 0x3E3A5E,
                accent: 0x6F4C9B,
                onAccent: 0xFFFFFF,
                green: 0x35694A,
                red: 0xA13A60,
                yellow: 0x7F500A,
                cyan: 0x22607A,
                purple: 0x6F4C9B,
                orange: 0x96452F,
                dark: false
            )
        ),
    ]
}
