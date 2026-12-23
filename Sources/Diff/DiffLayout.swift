import Foundation

enum DiffLayout: String, CaseIterable {
    case unified, split

    static let options = allCases.map { (label: $0.rawValue.capitalized, value: $0) }

    /// The choice was once saved as split or not.
    static var saved: DiffLayout {
        if UserDefaults.standard.object(forKey: "split") as? Bool == false { return .unified }
        return .split
    }
}
