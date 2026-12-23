import SwiftUI

/// Initials: round for people, square for org/team.
struct Avatar: View {
    let handle: String
    var size: CGFloat = 24
    /// Initials show until the picture loads, or when there is none.
    var picture: URL?

    private var fontSize: CGFloat {
        if size < 28 { return 10 }
        return 11
    }

    private var cornerRadius: CGFloat {
        let isTeam = handle.contains("/")
        if isTeam { return Radius.small }
        return size / 2
    }

    var body: some View {
        if let picture {
            AsyncImage(url: picture) {
                $0.resizable().interpolation(.high)
            } placeholder: {
                initials
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        } else {
            initials
        }
    }

    @ViewBuilder private var initials: some View {
        let name = handle.split(separator: "/").last.map(String.init) ?? handle
        Text(name.prefix(2).uppercased())
            .font(.geist(fontSize, .semibold))
            .foregroundStyle(Color.soft)
            .frame(width: size, height: size)
            .background(Color.highest, in: RoundedRectangle(cornerRadius: cornerRadius))
    }
}
