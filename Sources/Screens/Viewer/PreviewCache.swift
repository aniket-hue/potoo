import Foundation

final class PreviewCache {
    let files = NSCache<NSString, NSAttributedString>()

    init() {
        files.countLimit = 24
        files.totalCostLimit = 32 * 1024 * 1024
    }
}
