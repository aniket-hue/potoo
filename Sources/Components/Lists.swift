import SwiftUI

/// The arrow on a folder or group that opens in place.
struct Disclosure: View {
    let open: Bool

    private var degrees: Double {
        if open { return 90 }
        return 0
    }

    var body: some View {
        Symbol("chevron-right")
            .rotationEffect(.degrees(degrees))
            .animation(Motion.quick, value: open)
    }
}

/// Folds a file down to its header.
struct FoldButton: View {
    let open: Bool
    let toggle: () -> Void

    private var label: String {
        if open { return "Fold file" }
        return "Unfold file"
    }

    var body: some View {
        Button {
            withAnimation(Motion.quick, toggle)
        } label: {
            Disclosure(open: open)
                .foregroundStyle(Color.muted)
                .frame(width: 24, height: Size.small)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// One row in any sidebar: filters, files, folders, repositories, settings pages.
struct ListRow<Trailing: View>: View {
    let title: String
    var symbol = ""
    var tint = Color.muted
    var indent: CGFloat = 0
    var selected = false
    let action: () -> Void
    @ViewBuilder let trailing: () -> Trailing
    @AppStorage("compactRows") private var compactRows = false
    @ViewState private var hovered = false

    private var fill: Color {
        if selected { return .highest }
        if hovered { return .high }
        return .clear
    }

    private var symbolColor: Color {
        if selected && tint == .muted { return .link }
        return tint
    }

    private var textColor: Color {
        if selected || hovered { return .text }
        return .soft
    }

    private var weight: Font.Weight {
        if selected { return .medium }
        return .regular
    }

    private var height: CGFloat {
        if compactRows { return Size.small }
        return Size.control
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                if !symbol.isEmpty { Symbol(symbol).foregroundStyle(symbolColor) }
                Text(verbatim: title).font(.geist(.body, weight))
                    .foregroundStyle(textColor)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: Space.xs)
                trailing()
                    .font(.numeric)
                    .foregroundStyle(Color.muted)
            }
            .padding(.leading, Space.s + indent)
            .padding(.trailing, Space.s)
            .frame(height: height)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.control))
            .contentShape(Rectangle())
            .animation(Motion.hover, value: hovered)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .selectedTrait(selected)
    }
}

extension ListRow where Trailing == EmptyView {
    init(
        title: String,
        symbol: String = "",
        tint: Color = .muted,
        indent: CGFloat = 0,
        selected: Bool = false,
        action: @escaping () -> Void
    ) {
        self.init(
            title: title,
            symbol: symbol,
            tint: tint,
            indent: indent,
            selected: selected,
            action: action,
            trailing: { EmptyView() }
        )
    }
}

/// Label above a sidebar or dropdown section, with room for one small action.
struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.xs) {
            Text(title)
                .font(.geist(.caption, .medium))
                .foregroundStyle(Color.muted)
                .lineLimit(1)
            Spacer(minLength: Space.xs)
            trailing()
        }
        .padding(.leading, Space.s)
        .padding(.trailing, Space.xs)
        .frame(height: Size.small)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String) { self.init(title: title, trailing: { EmptyView() }) }
}
