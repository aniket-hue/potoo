import SwiftUI

/// The only animations in the app. Moving between files with the keyboard stays instant, since it repeats all day.
enum Motion {
    /// Hover and press.
    static var hover: Animation? { unlessReduced(.easeOut(duration: 0.12)) }
    /// Dropdowns, segments, checks and folders.
    static var quick: Animation? { unlessReduced(.snappy(duration: 0.2)) }
    /// Whole screens and the comment panel.
    static var page: Animation? { unlessReduced(.smooth(duration: 0.26)) }

    private static func unlessReduced(_ animation: Animation) -> Animation? {
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            || UserDefaults.standard.bool(forKey: "reduceMotion")
        {
            return nil
        }

        return animation
    }
}
