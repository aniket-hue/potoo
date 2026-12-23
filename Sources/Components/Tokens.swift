import SwiftUI

/// Text sizes for the interface. Code has its own size in Settings.
extension CGFloat {
    static let caption: CGFloat = 13, label: CGFloat = 14, body: CGFloat = 15, title: CGFloat = 16
}

extension Font {
    static func geist(_ size: CGFloat = .body, _ weight: Weight = .regular) -> Font {
        .custom("Geist-Regular", fixedSize: size).weight(weight)
    }

    static let pageHeading = Font.custom("DMSans-9ptRegular", fixedSize: 22).weight(.semibold)
    static let subheading = Font.custom("DMSans-9ptRegular", fixedSize: 18).weight(.semibold)
    static let label = geist(.label)
    /// Counts, times and sizes: even digits, so columns line up.
    static let numeric = geist(.caption).monospacedDigit()
    /// Code only: paths, hashes, branches and queries.
    static let metadata = Font.custom("DMMono-Regular", fixedSize: 13)
}

// The whole layout uses these steps. Add a step here before using a new number in a screen.
enum Space {
    static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24
}

enum Size {
    /// Buttons, fields, chips and list rows share one height, so anything on a line aligns.
    static let control: CGFloat = 32
    static let small: CGFloat = 28
    /// A menu row with a second line.
    static let tall: CGFloat = 48
    static let header: CGFloat = 40
    static let bar: CGFloat = 48
    static let footer: CGFloat = 32
    static let rail: CGFloat = 48
    static let dock: CGFloat = 38
    static let search: CGFloat = 380
}

enum Radius {
    static let small: CGFloat = 6, control: CGFloat = 10, card: CGFloat = 14
}
