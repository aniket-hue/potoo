import SwiftUI

/// A titled card of settings rows.
struct SettingsGroup<Content: View>: View {
    let title: String

    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title)
                .font(.geist(.label, .medium))
                .foregroundStyle(Color.muted)
            VStack(spacing: 0, content: content).card()
        }
    }
}

struct SettingsRow<Control: View>: View {
    let title: String
    var detail = ""

    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(spacing: Space.l) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.label)
                        .foregroundStyle(Color.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
            control().fixedSize()
        }
        .padding(.horizontal, Space.l)
        .padding(.vertical, Space.m)
        .frame(minHeight: 60)
        // The last row's line falls under the card's own border.
        .edge(.bottom, .rowLine)
    }
}

struct SettingsToggle: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    init(_ title: String, _ detail: String, _ isOn: Binding<Bool>) {
        self.title = title
        self.detail = detail
        _isOn = isOn
    }

    var body: some View {
        SettingsRow(title: title, detail: detail) {
            Toggle(title, isOn: $isOn)
                .labelsHidden().toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

struct SettingsMenu<Value: Hashable>: View {
    let options: [(label: String, value: Value)]
    @Binding var selection: Value

    var body: some View {
        Menu {
            Picker("", selection: $selection) {
                ForEach(options, id: \.value) { Text($0.label).tag($0.value) }
            }.pickerStyle(.inline).labelsHidden()
        } label: {
            // A saved group or filter may be gone, and then the first option is what applies.
            MenuFace(value: (options.first { $0.value == selection } ?? options[0]).label)
        }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }
}
