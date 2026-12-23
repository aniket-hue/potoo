import SwiftUI

/// Quiet folder, clear file name. The folder shortens first.
struct PathLabel: View {
    let path: String

    var body: some View {
        let name = path as NSString
        HStack(spacing: 0) {
            if !name.deletingLastPathComponent.isEmpty {
                Text(verbatim: name.deletingLastPathComponent + "/")
                    .foregroundStyle(Color.muted)
                    .truncationMode(.head)
            }

            Text(verbatim: name.lastPathComponent)
                .foregroundStyle(Color.text)
                .layoutPriority(1)
        }
        .font(.metadata)
        .lineLimit(1)
    }
}
