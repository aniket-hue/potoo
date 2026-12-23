import SwiftUI

/// One sideways position per file, so every line of a diff moves together while comments stay put.
final class SideScroll: ObservableObject {
    @Published private var offsets: [String: CGFloat] = [:]
    @Published private(set) var content: [String: CGFloat] = [:]
    @Published private(set) var visible: [String: CGFloat] = [:]
    /// The file the scroll bar controls: the last one pointed at or selected.
    @Published private(set) var current: String?
    private var pointed: Target?
    private var sideways = false
    private var monitor: Any?

    func limit(_ path: String) -> CGFloat {
        guard let content = content[path], let visible = visible[path] else { return 0 }
        return max(0, content - visible)
    }

    func offset(_ path: String) -> CGFloat { min(offsets[path] ?? 0, limit(path)) }

    func move(_ path: String, to value: CGFloat) {
        let next = min(max(0, value), limit(path))
        if next != offsets[path] { offsets[path] = next }
    }

    func setContent(_ path: String, _ width: CGFloat) { if content[path] != width { content[path] = width } }
    func setVisible(_ path: String, _ width: CGFloat) { if visible[path] != width { visible[path] = width } }
    func show(_ path: String?) { if current != path { current = path } }

    func point(_ target: Target, inside: Bool) {
        if inside {
            pointed = target
            show(target.path)
        } else if pointed == target {
            pointed = nil
        }
    }

    // Rows are lazy and comments sit between them, so a real horizontal ScrollView can't hold only the code.
    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self, self.take(event) else { return event }
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        pointed = nil
    }

    private func take(_ event: NSEvent) -> Bool {
        guard let path = pointed?.path, limit(path) > 0 else { return false }
        // A trackpad swipe keeps the direction it began with, so scrolling down never drifts sideways.
        let wheel = event.phase.isEmpty && event.momentumPhase.isEmpty
        if wheel || event.phase.contains(.began) {
            sideways = abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY)
        }

        guard sideways else { return false }
        var step = event.scrollingDeltaX
        if !event.hasPreciseScrollingDeltas { step *= 10 }
        move(path, to: offset(path) - step)
        return true
    }
}

/// Code that follows its file's sideways position. Only this small view redraws while scrolling.
struct SideScrolled<Content: View>: View {
    @ObservedObject var scroll: SideScroll
    let path: String
    let content: Content
    var body: some View { content.offset(x: -scroll.offset(path)) }
}

struct SideScrollBar: View {
    @ObservedObject var scroll: SideScroll
    @ViewState private var start: CGFloat?
    @ViewState private var hovered = false

    private var opacity: Double {
        if hovered || start != nil { return 0.9 }
        return 0.55
    }

    var body: some View {
        if let path = scroll.current, scroll.limit(path) > 0, let content = scroll.content[path],
            let visible = scroll.visible[path]
        {
            GeometryReader { track in
                let width = max(40, track.size.width * visible / content)
                let travel = max(1, track.size.width - width)
                let limit = scroll.limit(path)
                Capsule().fill(Color.muted.opacity(opacity))
                    .frame(width: width, height: 6)
                    .frame(height: 14)
                    .contentShape(Rectangle())
                    .offset(x: scroll.offset(path) / limit * travel)
                    .onHover { hovered = $0 }
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .global)
                            .onChanged { drag in
                                let from = start ?? scroll.offset(path)
                                start = from
                                scroll.move(path, to: from + drag.translation.width / travel * limit)
                            }
                            .onEnded { _ in start = nil }
                    )
            }
            .frame(height: 14)
            .padding(.horizontal, Space.l)
            .background(Color.canvas)
            .edge(.top)
            .accessibilityElement()
            .accessibilityLabel("Scroll code sideways")
            .accessibilityAdjustableAction { direction in
                var step: CGFloat = -80
                if direction == .increment { step = 80 }
                scroll.move(path, to: scroll.offset(path) + step)
            }
        }
    }
}
