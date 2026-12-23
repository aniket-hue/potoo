import SwiftUI

/// A waiting comment under its line in the diff.
struct PendingCard: View {
    let note: PendingNote
    let edit: () -> Void
    let remove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Tag("Not sent yet", .amber)
                Text(note.target.label)
                    .font(.numeric)
                    .foregroundStyle(Color.muted)
                Spacer(minLength: Space.s)
                Button("Edit", action: edit).buttonStyle(StudioButton(small: true))
                Button("Delete", action: remove).buttonStyle(StudioButton(small: true))
            }

            Markdown(source: note.body)
        }
        .padding(Space.m)
        .card(.surface)
        .padding(Space.m)
        .background(Color.canvas)
    }
}
