import SwiftUI

struct StudioSplit<Sidebar: View, Detail: View>: View {
    @Binding var width: Double
    let minimumDetail: CGFloat
    var hidden = false
    @ViewBuilder let sidebar: () -> Sidebar
    @ViewBuilder let detail: () -> Detail
    @GestureState private var drag: CGFloat?
    @ViewState private var hovering = false

    private var highlighted: Bool { hovering || drag != nil }

    private var dividerColor: Color {
        if highlighted { return .studioAccent }
        return .border
    }

    private var dividerWidth: CGFloat {
        if highlighted { return 2 }
        return 1
    }

    private func sidebarSpace(_ visible: CGFloat) -> CGFloat {
        if hidden { return 0 }
        return visible
    }

    var body: some View {
        GeometryReader { geometry in
            let limit = max(220, geometry.size.width - minimumDetail)
            let start = min(max(220, width), limit)
            let visible = min(max(220, start + (drag ?? 0)), limit)
            HStack(spacing: 0) {
                sidebar().padding(.top, Space.s)
                    // Rows end above ModeDock, so it never covers one.
                    .padding(.bottom, Size.dock + Space.m * 2)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .frame(width: visible)
                    .background(Color.rail)
                    // Hidden, not removed: it keeps its scroll place, open folders and shortcuts.
                    .covered(hidden)
                    .frame(width: sidebarSpace(visible), alignment: .leading)
                    .clipped()
                detail().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .overlay(alignment: .leading) {
                if !hidden {
                    Rectangle().fill(dividerColor)
                        .frame(width: dividerWidth)
                        .animation(Motion.hover, value: highlighted)
                        .frame(width: 10)
                        .contentShape(Rectangle())
                        .onHover(perform: hover)
                        .onDisappear { hover(false) }
                        .gesture(
                            DragGesture(minimumDistance: 1, coordinateSpace: .global)
                                .updating($drag) { value, state, _ in state = value.translation.width }
                                .onEnded { value in
                                    width = min(max(220, start + value.translation.width), limit)
                                }
                        )
                        .accessibilityElement()
                        .accessibilityLabel("Sidebar width")
                        .accessibilityValue("\(Int(visible)) points")
                        .accessibilityAdjustableAction { direction in
                            var step: CGFloat = -20
                            if direction == .increment { step = 20 }
                            width = min(max(220, start + step), limit)
                        }
                        .offset(x: visible - 5)
                }
            }
        }
    }

    private func hover(_ inside: Bool) {
        guard hovering != inside else { return }
        hovering = inside
        if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() }
    }
}
