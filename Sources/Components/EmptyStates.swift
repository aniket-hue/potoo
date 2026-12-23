import SwiftUI

/// One line of status text: empty lists, warnings and errors.
struct Notice: View {
    let text: String
    let color: Color

    init(_ text: String, _ color: Color = .muted) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.label)
            .foregroundStyle(color)
            .lineSpacing(3)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Space.s)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Centred message for a screen with nothing to show.
struct EmptyState<Action: View>: View {
    let symbol: String
    let title: String
    var detail = ""

    @ViewBuilder let action: () -> Action

    var body: some View {
        VStack(spacing: Space.s) {
            Symbol(symbol, 36)
                .foregroundStyle(Color.muted)
                .padding(.bottom, Space.xs)
            Text(title)
                .font(.geist(.title, .semibold))
                .foregroundStyle(Color.text)
            if !detail.isEmpty {
                Text(detail)
                    .font(.label)
                    .foregroundStyle(Color.muted)
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)
                    .frame(maxWidth: 420)
            }

            action().padding(.top, Space.s)
        }
        .padding(Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension EmptyState where Action == EmptyView {
    init(symbol: String, title: String, detail: String = "") {
        self.init(symbol: symbol, title: title, detail: detail, action: { EmptyView() })
    }
}
