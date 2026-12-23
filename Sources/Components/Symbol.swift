import SwiftUI

/// Icons are drawn on a 24-unit grid, so 12, 18, 24 and 36 land on whole pixels. Other sizes look soft.
struct Symbol: View {
    let name: String
    let size: CGFloat

    init(_ name: String, _ size: CGFloat = 18) {
        self.name = name
        self.size = size
    }

    // The command-line build bundles individual files without an asset catalog.
    private static let icons: [String: NSImage] = {
        var images: [String: NSImage] = [:]
        for url in Bundle.main.urls(forResourcesWithExtension: "png", subdirectory: nil) ?? [] {
            images[url.deletingPathExtension().lastPathComponent] = NSImage(contentsOf: url)
        }

        return images
    }()

    var body: some View {
        if let icon = Self.icons[name] {
            Image(nsImage: icon).renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
