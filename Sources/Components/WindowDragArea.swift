import SwiftUI

/// Empty header space that moves the window, since the title bar is hidden.
struct WindowDragArea: NSViewRepresentable {
    var settings = false

    final class DragView: NSView {
        var settings = false
        private var titles: NSKeyValueObservation?
        private var moves: [NSObjectProtocol] = []
        private static let lights: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]

        deinit { moves.forEach(NotificationCenter.default.removeObserver) }

        /// The system places its buttons for a shorter bar than ours, and puts them back on resize.
        private func centerLights() {
            guard let window, !window.styleMask.contains(.fullScreen) else { return }
            for button in Self.lights.compactMap(window.standardWindowButton) {
                guard let bar = button.superview else { continue }
                // Counted from the top of the title bar, which stays put while the window resizes.
                let top = ((Size.bar - button.frame.height) / 2).rounded()
                var y = top
                if !bar.isFlipped { y = bar.bounds.height - top - button.frame.height }
                if abs(button.frame.minY - y) > 0.5 { button.setFrameOrigin(NSPoint(x: button.frame.minX, y: y)) }
            }
        }

        private func watchLights() {
            moves.forEach(NotificationCenter.default.removeObserver)
            moves = Self.lights.compactMap { window?.standardWindowButton($0) }.map { button in
                button.postsFrameChangedNotifications = true
                return NotificationCenter.default.addObserver(
                    forName: NSView.frameDidChangeNotification,
                    object: button,
                    queue: nil
                ) { [weak self] _ in
                    self?.centerLights()
                    // The system can still place a button after telling us it moved, so check again once it has finished.
                    DispatchQueue.main.async { self?.centerLights() }
                }
            }

            centerLights()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            titles = nil
            watchLights()
            guard settings, let window else { return }
            // SwiftUI shows the system title again after layout, on top of ours.
            titles = window.observe(\.titleVisibility) { window, _ in
                if window.titleVisibility != .hidden { window.titleVisibility = .hidden }
            }

            DispatchQueue.main.async { [weak self, weak window] in
                guard let window, self?.window === window else { return }
                if window.titleVisibility != .hidden { window.titleVisibility = .hidden }
                if !window.titlebarAppearsTransparent { window.titlebarAppearsTransparent = true }
                if !window.styleMask.contains(.fullSizeContentView) { window.styleMask.insert(.fullSizeContentView) }
            }
        }

        override func mouseDown(with event: NSEvent) {
            if event.clickCount == 2 { window?.performZoom(nil) } else { window?.performDrag(with: event) }
        }
    }

    func makeNSView(context: Context) -> NSView {
        let view = DragView()
        view.settings = settings
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
