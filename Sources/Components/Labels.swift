import SwiftUI

/// "file" for 1, "files" for any other count.
func plural(_ word: String, _ count: Int) -> String {
    if count == 1 { return word }
    return word + "s"
}

/// Small tinted label: Draft, Conflicts, Resolved, bot, Local.
struct Tag: View {
    let text: String
    let color: Color

    init(_ text: String, _ color: Color = .muted) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(verbatim: text)
            .font(.geist(.caption, .medium))
            .foregroundStyle(color)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .frame(height: 22)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: Radius.small))
    }
}

/// Git names in code type: branches and commit hashes.
struct CodeTag: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(verbatim: text)
            .font(.metadata)
            .foregroundStyle(Color.link)
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, 6)
            .frame(height: 24)
            .background(Color.high, in: RoundedRectangle(cornerRadius: Radius.small))
    }
}

struct DiffStat: View {
    let added: Int
    let removed: Int
    /// Grey in long lists, so green and red keep their meaning in the code.
    var quiet = false

    private var addedColor: Color {
        if added > 0 && !quiet { return .mint }
        return .muted
    }

    private var removedColor: Color {
        if removed > 0 && !quiet { return .coral }
        return .muted
    }

    var body: some View {
        HStack(spacing: Space.xs) {
            Text("+" + compact(added)).foregroundStyle(addedColor)
            Text("−" + compact(removed)).foregroundStyle(removedColor)
        }
        .font(.numeric)
        .fixedSize()
        .help("+\(added) −\(removed)")
    }
}

struct KeyCap: View {
    let key: String
    init(_ key: String) { self.key = key }

    var body: some View {
        Text(key)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color.soft)
            .padding(.horizontal, 5)
            .frame(minWidth: 20)
            .frame(height: 20)
            .background(Color.highest, in: RoundedRectangle(cornerRadius: Radius.small))
            .fixedSize()
    }
}

struct KeyHint: View {
    let key: String
    let label: String

    init(_ key: String, _ label: String) {
        self.key = key
        self.label = label
    }

    var body: some View {
        HStack(spacing: 6) {
            KeyCap(key)
            Text(label)
                .font(.geist(.caption))
                .foregroundStyle(Color.muted)
        }.fixedSize()
    }
}
