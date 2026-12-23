import SwiftUI

/// Equatable, so scrolling past a file or opening a comment doesn't rebuild every visible line.
struct CodeLine: View, Equatable {
    let style: CodeStyle
    let numbers: Bool
    let wrap: Bool
    let cache: LineCache
    let row: PatchLine
    let other: PatchLine?
    let old: Bool
    let layout: DiffLayout
    let target: Target
    let hover: LineHover
    let scroll: SideScroll
    let gutter: Gutter
    let drag: GestureState<Target?>
    let selecting: CodeSelection
    let select: (CGPoint) -> Void
    let comment: ((Target) -> Void)?
    @ViewState private var hovered = false
    @ViewState private var spot = Gutter.Spot()

    static func == (a: Self, b: Self) -> Bool {
        a.row.id == b.row.id && a.row.text == b.row.text && a.other?.text == b.other?.text && a.other?.id == b.other?.id
            && a.target == b.target && a.old == b.old && a.layout == b.layout
            && a.style == b.style && a.numbers == b.numbers && a.wrap == b.wrap
    }

    private var numberColor: Color {
        if row.left == nil { return .plusText }
        if row.right == nil { return .minusText }
        return .muted
    }

    /// The line on the other side. An unchanged row has itself there, so it has nothing to compare.
    private var comparison: PatchLine? {
        if other?.id == row.id { return nil }
        return other
    }

    private var changedWords: NSColor {
        if old { return NSColor(hex: style.scheme.red, alpha: 0.28) }
        return NSColor(hex: style.scheme.addedTint, alpha: 0.28)
    }

    private var commentable: Bool { comment != nil }

    private var gestures: GestureMask {
        if commentable { return .all }
        return .subviews
    }

    private var gutterTraits: AccessibilityTraits {
        if commentable { return .isButton }
        return []
    }

    private var gutterLabel: String {
        if commentable { return "Comment on line \(target.line)" }
        return "Line \(target.line)"
    }

    private var gutterHelp: String {
        if commentable { return "Click to comment, or drag across line numbers for a range" }
        return ""
    }

    private var styled: AttributedString {
        let key = "\(style.key)\n\(row.text)\n\(comparison?.text ?? "")" as NSString
        if let hit = cache.values.object(forKey: key) { return hit.text }
        let code = row.code
        let styled = NSMutableAttributedString(attributedString: Syntax.line(code, style: style))
        if let comparison {
            let second = comparison.code

            // Back up to a word edge, so a highlight never starts or ends inside a word.
            func whole(_ shared: String) -> String {
                var text = shared
                while let last = text.last, last.isLetter || last.isNumber || last == "_" { text.removeLast() }
                return text
            }

            let prefix = whole(code.commonPrefix(with: second))
            let tail = String(code.dropFirst(prefix.count))
            let rest = String(second.dropFirst(prefix.count))
            let suffix = whole(String(tail.reversed()).commonPrefix(with: String(rest.reversed())))
            let count = tail.utf16.count - suffix.utf16.count
            if count > 0 {
                styled.addAttribute(
                    .backgroundColor,
                    value: changedWords,
                    range: NSRange(location: prefix.utf16.count, length: count)
                )
            }
        }

        let result = LineCache.Result(AttributedString(styled))
        cache.values.setObject(result, forKey: key, cost: 256 + styled.length * 16)
        return result.text
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            HStack(spacing: 0) {
                if hovered && commentable {
                    Symbol("add", 12)
                        .foregroundStyle(Color.onAccent)
                        .frame(width: 14, height: 14)
                        .background(Color.studioAccent, in: RoundedRectangle(cornerRadius: 5))
                        .frame(width: 18, height: style.rowHeight)
                } else {
                    Text(String(row.text.prefix(1)))
                        .foregroundStyle(numberColor)
                        .frame(width: 18, height: style.rowHeight)
                }

                if numbers {
                    if layout == .split {
                        number(target.line)
                    } else {
                        number(row.left)
                        number(row.right)
                    }
                }
            }
            .frame(minHeight: style.rowHeight, maxHeight: .infinity, alignment: .top)
            .background(row.gutterColor)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(target.path))
                    .updating(drag) { value, state, _ in state = gutter.range(from: target, drag: value) }
                    .onEnded { value in comment?(gutter.range(from: target, drag: value)) },
                including: gestures
            )
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(gutterTraits)
            .accessibilityLabel(gutterLabel)
            .accessibilityAction { comment?(target) }
            .help(gutterHelp)
            Group {
                if wrap {
                    text.fixedSize(horizontal: false, vertical: true)
                } else {
                    SideScrolled(scroll: scroll, path: target.path, content: text.fixedSize())
                }
            }.frame(minWidth: 0, maxWidth: .infinity, minHeight: style.rowHeight, alignment: .leading)
                .clipped()
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(target.path))
                } action: { frame in
                    spot.frame = frame
                    gutter.add(spot, at: target)
                    scroll.setVisible(target.path, frame.width)
                }
                .padding(.leading, Space.s)
                .contentShape(Rectangle()).textPointer()
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named(target.path))
                        .onChanged { select($0.location) }
                        .onEnded { _ in selecting.drop() }
                )
                .contextMenu { Button("Copy") { selecting.copy() }.disabled(selecting.text.isEmpty) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .font(.custom("DMMono-Regular", fixedSize: CGFloat(style.size)))
        .background(row.color)
        .contentShape(Rectangle())
        // A row scrolled back into view keeps its old place, so no new frame is reported.
        .onAppear { gutter.add(spot, at: target) }
        .onChange(of: target) { old, new in
            gutter.remove(spot, at: old)
            gutter.add(spot, at: new)
        }
        .onDisappear {
            gutter.remove(spot, at: target)
            scroll.point(target, inside: false)
        }
        .onHover { inside in
            hovered = inside
            scroll.point(target, inside: inside)
            if inside { hover.target = target } else if hover.target == target { hover.target = nil }
        }
    }

    private var text: some View {
        Text(styled)
            .frame(minHeight: style.rowHeight)
            .background(alignment: .topLeading) {
                SelectedCode(
                    selection: selecting,
                    row: row,
                    path: target.path,
                    column: .init(layout, side: target.side),
                    layout: {
                        gutter.frame(target).map { CodeLayout(row.code, font: style.font, wrap: wrap, size: $0.size) }
                    },
                    lineBreak: CGFloat(style.size) * 0.6
                )
            }
    }

    private func number(_ value: Int?) -> some View {
        Text(value.map(String.init) ?? "").foregroundStyle(numberColor)
            .frame(
                width: max(34, CGFloat(String(target.line).count * style.size) * 0.64 + 6),
                height: style.rowHeight,
                alignment: .leading
            )
    }
}

extension View {
    @ViewBuilder func textPointer() -> some View {
        if #available(macOS 15, *) { pointerStyle(.horizontalText) } else { self }
    }
}
