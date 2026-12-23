import SwiftUI

/// How much of the PR is read: a count and a bar that fills.
struct ViewedProgress: View {
    let done: Int
    let total: Int

    var body: some View {
        let part = CGFloat(done) / CGFloat(max(1, total))
        HStack(spacing: Space.s) {
            Text("\(done) of \(total) viewed")
                .font(.numeric)
                .foregroundStyle(Color.muted).contentTransition(.numericText())
            Capsule()
                .fill(Color.highest)
                .frame(width: 72, height: 4)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.mint)
                        .frame(width: 72 * part, height: 4)
                }
        }
        .fixedSize()
        .animation(Motion.quick, value: done)
        .accessibilityElement(children: .combine)
    }
}
