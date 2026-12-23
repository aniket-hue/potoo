import SwiftUI

/// Page title, a quiet count, and actions on the right.
struct PageHeader<Trailing: View>: View {
    let title: String
    var detail = ""

    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.s) {
            Text(verbatim: title)
                .font(.pageHeading)
                .foregroundStyle(Color.text)
                .textSelection(.enabled)
            if !detail.isEmpty { Text(detail).font(.numeric).foregroundStyle(Color.muted) }
            Spacer(minLength: Space.s)
            trailing()
        }.frame(minHeight: Size.control)
    }
}

struct StudioFooter<Content: View>: View {
    /// Set where the bar holds controls and not only hints.
    var always = false
    @AppStorage("showFooter") private var showFooter = true

    @ViewBuilder let content: () -> Content

    var body: some View {
        if showFooter || always {
            HStack(spacing: Space.l, content: content)
                .font(.geist(.caption))
                .foregroundStyle(Color.muted)
                .padding(.horizontal, Space.l)
                .frame(height: Size.footer)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.lowest)
                .edge(.top)
        }
    }
}
