import SwiftUI

/// The open files, one tab each.
struct FileTabs: View {
    let files: [Entry]
    @Binding var selected: String?
    let close: (Entry) -> Void
    @Namespace private var tabLine

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(files, id: \.path) { file in
                        let active = file.path == selected
                        HStack(spacing: 6) {
                            Button {
                                selected = file.path
                            } label: {
                                HStack(spacing: 6) {
                                    Symbol(fileSymbol(file.path))
                                    Text((file.path as NSString).lastPathComponent).font(
                                        .geist(.label, tabWeight(active: active))
                                    )
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .frame(maxWidth: 210)
                                    .fixedSize()
                                }
                                .frame(height: Size.control)
                                .contentShape(Rectangle())
                            }.help(file.path)
                            Button {
                                close(file)
                            } label: {
                                Symbol("close")
                                    .frame(width: 20, height: Size.control)
                                    .contentShape(Rectangle())
                            }
                            .foregroundStyle(Color.muted)
                            .help("Close \(file.path)")
                            .accessibilityLabel("Close \(file.path)")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.label(active: active))
                        .tabChrome(active: active, in: tabLine)
                        .id(file.path)
                        .transition(.opacity)
                    }
                }
                .padding(.horizontal, Space.s)
                .animation(Motion.quick, value: selected)
                .animation(Motion.quick, value: files.count)
            }
            .frame(height: Size.bar)
            .background(Color.rail)
            .edge(.bottom)
            .onChange(of: selected) { if let selected { proxy.scrollTo(selected) } }
        }
    }

    private func tabWeight(active: Bool) -> Font.Weight {
        if active { return .medium }
        return .regular
    }
}
