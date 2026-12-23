import Foundation

/// Lists and file changes kept in memory, so going back to one is instant.
final class ReadCache {
    final class Page {
        let items: [Pull]
        let total: Int

        init(_ items: [Pull], total: Int) {
            self.items = items
            self.total = total
        }
    }

    final class Patch {
        let files: [Change]
        init(_ files: [Change]) { self.files = files }
    }

    let pages = NSCache<NSString, Page>()
    let patches = NSCache<NSString, Patch>()

    init() {
        pages.countLimit = 8
        patches.countLimit = 10
        patches.totalCostLimit = 24 * 1024 * 1024
    }

    func clear() {
        pages.removeAllObjects()
        patches.removeAllObjects()
    }
}
