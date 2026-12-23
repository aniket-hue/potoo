import SwiftUI

/// The text box shared by the comment panel and the review panel.
struct MarkdownEditor: View {
    @Binding var text: String
    let preview: Bool
    let prompt: String
    let height: CGFloat
    var focused: FocusState<Bool>.Binding

    var body: some View {
        Group {
            if preview {
                ThinScroll {
                    if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Nothing to preview.")
                            .foregroundStyle(Color.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Markdown(source: text)
                    }
                }.padding(Space.l)
            } else {
                // TextEditor insets its text by 5pt, so 11 + 5 lines it up with the 16pt header.
                TextEditor(text: $text)
                    .font(.geist(.body))
                    .foregroundStyle(Color.text)
                    .background(ThinBars())
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 11)
                    .padding(.vertical, Space.m)
                    .focused(focused)
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text(prompt)
                                .font(.geist(.body))
                                .foregroundStyle(Color.muted)
                                .padding(.horizontal, Space.l)
                                .padding(.vertical, Space.m)
                                .allowsHitTesting(false)
                        }
                    }
            }
        }
        .frame(height: height)
        .background(Color.lowest)
    }
}

/// Replacement lines the author can accept with one click on GitHub.
func suggestion(_ code: String) -> String {
    // The fence must be longer than any fence inside the code.
    var fence = "```"
    while code.contains(fence) { fence += "`" }
    return "\(fence)suggestion\n\(code)\n\(fence)\n"
}
