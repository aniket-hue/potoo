import SwiftUI

/// The app's scroll bar: the native scroller with only its drawing changed, so dragging, fading and VoiceOver still work.
final class ThinScroller: NSScroller {
    private var hovered = false { didSet { if hovered != oldValue { needsDisplay = true } } }
    private var hover: NSTrackingArea?

    override class var isCompatibleWithOverlayScrollers: Bool { self == ThinScroller.self }

    /// Used when bars are always shown, where they take their own strip beside the content.
    override class func scrollerWidth(for controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style)
        -> CGFloat
    {
        if scrollerStyle == .legacy { return 12 }
        return super.scrollerWidth(for: controlSize, scrollerStyle: scrollerStyle)
    }

    override func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {}

    override func drawKnob() {
        let knob = rect(for: .knob)
        guard !knob.isEmpty else { return }
        let thickness: CGFloat = 6
        let bar: NSRect
        if bounds.width > bounds.height {
            bar = NSRect(
                x: knob.minX + 2,
                y: bounds.midY - thickness / 2,
                width: max(0, knob.width - 4),
                height: thickness
            )
        } else {
            bar = NSRect(
                x: bounds.midX - thickness / 2,
                y: knob.minY + 2,
                width: thickness,
                height: max(0, knob.height - 4)
            )
        }

        var opacity: CGFloat = 0.55
        if hovered || hitPart == .knob { opacity = 0.9 }
        NSColor(Color.muted).withAlphaComponent(opacity).setFill()
        NSBezierPath(roundedRect: bar, xRadius: thickness / 2, yRadius: thickness / 2).fill()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hover { removeTrackingArea(hover) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self
        )
        addTrackingArea(area)
        hover = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        hovered = true
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        hovered = false
    }
}

extension NSScrollView {
    /// Safe to call again: it only touches what the system or SwiftUI has put back.
    func useThinScrollers() {
        // Overlay bars float over the content and fade. The Settings choice wins over the system's mouse or trackpad rule.
        var style = NSScroller.Style.overlay
        if UserDefaults.standard.bool(forKey: "alwaysScrollBars") { style = .legacy }
        if scrollerStyle != style {
            scrollerStyle = style
            // SwiftUI sized the content for the old bar's strip, so ask it to measure again.
            tile()
            documentView?.needsLayout = true
            superview?.needsLayout = true
        }

        if !autohidesScrollers { autohidesScrollers = true }
        if hasVerticalScroller, !(verticalScroller is ThinScroller) { verticalScroller = ThinScroller() }
        if hasHorizontalScroller, !(horizontalScroller is ThinScroller) { horizontalScroller = ThinScroller() }
    }
}

/// A ScrollView with the app's bar. Use it instead of ScrollView everywhere.
struct ThinScroll<Content: View>: View {
    var axis: Axis.Set = .vertical
    @ViewBuilder let content: Content
    var body: some View { ScrollView(axis) { content.background(ThinBars()) } }
}

/// Sits inside scrolling content, or behind a TextEditor, and dresses the scroll view it finds.
struct ThinBars: NSViewRepresentable {
    // Read here so a change in Settings updates every open scroll view.
    @AppStorage("alwaysScrollBars") private var always = false

    func makeNSView(context: Context) -> Finder { Finder() }
    func updateNSView(_ view: Finder, context: Context) { view.apply() }

    final class Finder: NSView {
        private weak var found: NSScrollView?
        private var watches: [NSKeyValueObservation] = []

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        func apply() {
            dress()
            // SwiftUI may still be building the scroll view when this view joins it, so look again after its layout.
            DispatchQueue.main.async { [weak self] in self?.dress() }
        }

        private func dress() {
            guard window != nil, let scroll = enclosingScrollView ?? neighbour() else { return }
            scroll.useThinScrollers()
            guard scroll !== found else { return }
            found = scroll
            // Curly quotes and long dashes would break code in a comment or suggestion.
            if let text = scroll.documentView as? NSTextView {
                text.isAutomaticQuoteSubstitutionEnabled = false
                text.isAutomaticDashSubstitutionEnabled = false
                text.isAutomaticTextReplacementEnabled = false
            }

            // SwiftUI and the system put their own bar back when content grows or a mouse is plugged in.
            watches = [
                scroll.observe(\.scrollerStyle) { view, _ in view.useThinScrollers() },
                scroll.observe(\.hasVerticalScroller) { view, _ in view.useThinScrollers() },
                scroll.observe(\.verticalScroller) { view, _ in view.useThinScrollers() },
            ]
        }

        private func neighbour() -> NSScrollView? {
            var parent = superview
            while let view = parent {
                if let scroll = Self.search(view) { return scroll }
                parent = view.superview
            }

            return nil
        }

        /// Only a text editor is found from the side. Any other scroll view nearby dresses itself.
        private static func search(_ view: NSView) -> NSScrollView? {
            for child in view.subviews {
                if let scroll = child as? NSScrollView, scroll.documentView is NSTextView { return scroll }
                if let scroll = search(child) { return scroll }
            }

            return nil
        }
    }
}
