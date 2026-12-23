import SwiftUI

struct CodeView: NSViewRepresentable, Equatable {
    let styled: NSAttributedString
    let numbers: Bool
    let wrap: Bool
    let size: Int
    let bars: Bool

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.styled === rhs.styled && lhs.numbers == rhs.numbers && lhs.wrap == rhs.wrap && lhs.size == rhs.size
            && lhs.bars == rhs.bars
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let text = scroll.documentView as! NSTextView
        scroll.drawsBackground = false
        text.drawsBackground = false
        text.isEditable = false
        text.isRichText = true
        text.usesFindBar = true
        text.textContainerInset = NSSize(width: 10, height: 16)
        text.layoutManager?.allowsNonContiguousLayout = true
        scroll.hasVerticalRuler = true
        scroll.hasHorizontalRuler = false
        let ruler = LineNumbers(scrollView: scroll, orientation: .verticalRuler)
        ruler.clientView = text
        ruler.clipsToBounds = true
        scroll.verticalRulerView = ruler
        return scroll
    }

    func updateNSView(_ view: NSScrollView, context: Context) {
        guard let text = view.documentView as? NSTextView, let ruler = view.verticalRulerView as? LineNumbers else {
            return
        }

        view.rulersVisible = numbers
        view.hasHorizontalScroller = !wrap
        view.useThinScrollers()
        text.isHorizontallyResizable = !wrap
        text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = wrap
        if wrap {
            text.setFrameSize(NSSize(width: view.contentSize.width, height: text.frame.height))
        } else {
            text.textContainer?.containerSize = text.maxSize
        }

        if ruler.content !== styled {
            text.textStorage?.setAttributedString(styled)
            ruler.configure(styled, size: size)
        }

        ruler.needsDisplay = true
    }
}
