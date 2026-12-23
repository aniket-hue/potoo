import SwiftUI

/// What a screen adds to the shared header: the centre item and its trailing actions.
/// `key` names the state the views depend on, so the header redraws only when it changes.
struct HeaderAccessory: Equatable {
    let key: String
    let center: AnyView
    let trailing: AnyView
    static func == (a: Self, b: Self) -> Bool { a.key == b.key }
}

struct HeaderAccessoryKey: PreferenceKey {
    static var defaultValue: HeaderAccessory? { nil }

    static func reduce(value: inout HeaderAccessory?, nextValue: () -> HeaderAccessory?) {
        value = nextValue() ?? value
    }
}
