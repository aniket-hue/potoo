import SwiftUI

/// Two or more choices in one track.
struct Segmented<Value: Hashable>: View {
    let options: [(label: String, value: Value)]
    @Binding var selection: Value
    var expanded = false
    @Namespace private var track

    private var sidePadding: CGFloat {
        if expanded { return Space.xs }
        return Space.s + 2
    }

    private var maxWidth: CGFloat? {
        if expanded { return .infinity }
        return nil
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.label)
                        .font(.geist(.label, .medium))
                        .foregroundStyle(Color.label(active: on))
                        .lineLimit(1)
                        .padding(.horizontal, sidePadding)
                        .frame(maxWidth: maxWidth)
                        .frame(height: Size.control - 4)
                        .background {
                            if on {
                                RoundedRectangle(cornerRadius: Radius.control - 2).fill(Color.highest)
                                    .matchedGeometryEffect(id: "thumb", in: track)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .selectedTrait(on)
            }
        }
        .padding(2)
        .control(fill: .lowest)
        .animation(Motion.quick, value: selection)
    }
}
