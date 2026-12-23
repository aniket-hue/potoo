import SwiftUI

enum Check {
    case off, on, mixed

    init(_ isOn: Bool) {
        if isOn { self = .on } else { self = .off }
    }
}

struct CheckBox: View {
    let check: Check

    private var fill: Color {
        if check == .off { return .clear }
        return .studioAccent
    }

    private var stroke: Color {
        if check == .off { return .boxLine }
        return .clear
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.small).fill(fill)
            .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(stroke, lineWidth: 1))
            .overlay {
                if check == .on {
                    Symbol("check", 12)
                        .foregroundStyle(Color.onAccent)
                        .transition(
                            .scale(scale: 0.4).combined(with: .opacity)
                        )
                }

                if check == .mixed { Color.onAccent.frame(width: 8, height: 2) }
            }
            .frame(width: 18, height: 18)
            .animation(Motion.quick, value: check)
    }
}

struct SelectBox: View {
    let label: String
    var title = ""
    var mixed = false
    @Binding var isOn: Bool

    private var check: Check {
        if isOn { return .on }
        if mixed { return .mixed }
        return .off
    }

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                CheckBox(check: check)
                if !title.isEmpty { Text(title).font(.label).foregroundStyle(Color.soft) }
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .selectedTrait(isOn)
    }
}

struct StudioField: View {
    let prompt: String
    @Binding var text: String
    var onSubmit: () -> Void = {}
    @FocusState private var focus: Bool

    var body: some View {
        TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Color.muted)).textFieldStyle(.plain)
            .font(.label)
            .foregroundStyle(Color.text)
            .focused($focus)
            .onSubmit(onSubmit)
            .inputChrome(focused: focus)
    }
}

/// Looks like a search field but opens a palette.
struct SearchButton: View {
    let prompt: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s) {
                Symbol("search")
                Text(prompt)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                KeyCap("⌘K")
            }
            .font(.label)
            .foregroundStyle(Color.muted)
            .inputChrome()
            .frame(minWidth: 200, maxWidth: Size.search)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("k")
    }
}

/// Search row at the top of a dropdown.
struct PickerSearch: View {
    let prompt: String
    @Binding var text: String
    @FocusState private var focus: Bool

    var body: some View {
        HStack(spacing: Space.s) {
            Symbol("search").foregroundStyle(Color.muted)
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Color.muted))
                .textFieldStyle(.plain)
                .font(.label)
                .foregroundStyle(Color.text)
                .focused($focus)
        }
        .padding(.horizontal, Space.m)
        .frame(height: Size.header)
        .edge(.bottom)
        .onAppear { focus = true }
    }
}
