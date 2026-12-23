import SwiftUI

/// The highlight behind one line. Only this small view redraws while the mouse moves.
struct SelectedCode: View {
    @ObservedObject var selection: CodeSelection
    let row: PatchLine
    let path: String
    let column: CodeSelection.Column
    let layout: () -> CodeLayout?
    let lineBreak: CGFloat

    var body: some View {
        if let part = selection.part(of: row, path: path, column: column), let layout = layout() {
            Path { $0.addRects(layout.boxes(part.range, continues: part.continues, lineBreak: lineBreak)) }
                .fill(Color.studioAccent.opacity(0.38))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
