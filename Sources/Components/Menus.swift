import SwiftUI

/// Opens a dropdown: quiet label, value, chevron.
struct MenuFace: View {
    var label = ""
    let value: String
    var expanded = false

    var body: some View {
        HStack(spacing: Space.xs) {
            if !label.isEmpty { Text(label).foregroundStyle(Color.muted) }
            if expanded { Spacer(minLength: Space.s) }
            Text(verbatim: value)
                .fontWeight(.medium)
                .foregroundStyle(Color.text)
                .lineLimit(1)
                .truncationMode(.middle)
            Symbol("expand-more").foregroundStyle(Color.muted)
        }
        .font(.label)
        .padding(.leading, Space.s + 2)
        .padding(.trailing, 6)
        .frame(height: Size.control)
        .control(fill: .high)
        .contentShape(Rectangle())
    }
}

/// One option in any dropdown.
struct MenuRow: View {
    let title: String
    var symbol = ""
    var avatar = false
    var detail = ""
    var hint = ""
    var tag = ""
    var check = Check.off
    var highlighted = false
    let action: () -> Void
    @ViewState private var hovered = false

    private var checkSymbol: String {
        if check == .on { return "check" }
        return "pending"
    }

    private var height: CGFloat {
        if detail.isEmpty { return Size.control }
        return Size.tall
    }

    private var fill: Color {
        if hovered || highlighted { return .highest }
        return .clear
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                // Icons and avatars share one slot, so every title starts at the same x.
                if !symbol.isEmpty { Symbol(symbol).foregroundStyle(Color.muted).frame(width: 24) }
                if avatar { Avatar(handle: title).frame(width: 24) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                        .font(.geist(.label, .medium))
                        .foregroundStyle(Color.text)
                    if !detail.isEmpty {
                        Text(verbatim: detail)
                            .font(.geist(.caption))
                            .foregroundStyle(Color.muted)
                            .truncationMode(
                                .middle
                            )
                    }
                }.lineLimit(1)
                Spacer(minLength: Space.s)
                if !tag.isEmpty { Tag(tag, .amber) }
                if !hint.isEmpty {
                    Text(verbatim: hint)
                        .font(.geist(.caption))
                        .foregroundStyle(Color.muted)
                        .lineLimit(1)
                }

                if check != .off { Symbol(checkSymbol).foregroundStyle(Color.link) }
            }
            .padding(.horizontal, Space.s)
            .frame(height: height)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.control))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .selectedTrait(check == .on)
    }
}

/// A short single-choice dropdown (sort order, PR state).
struct OptionList: View {
    let options: [(label: String, value: String)]
    let selected: String
    let pick: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                MenuRow(title: option.label, check: Check(option.value == selected)) { pick(option.value) }
            }
        }
        .padding(Space.xs)
        .frame(width: 240)
        .dropdownChrome()
    }
}
