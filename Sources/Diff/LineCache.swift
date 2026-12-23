import Foundation

final class LineCache {
    final class Result {
        let text: AttributedString
        init(_ text: AttributedString) { self.text = text }
    }

    let values = NSCache<NSString, Result>()

    init() {
        values.countLimit = 3000
        values.totalCostLimit = 8 * 1024 * 1024
    }
}
