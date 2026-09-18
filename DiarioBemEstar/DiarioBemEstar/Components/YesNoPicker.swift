import SwiftUI

/// Pergunta de sim/não com um terceiro estado: "sem resposta".
///
/// Tocar de novo na opção já escolhida limpa a resposta — assim o usuário
/// consegue dizer "prefiro não responder", e a estatística respeita isso.
struct YesNoPicker: View {
    let title: String
    var symbol: String?
    @Binding var value: Bool?

    var body: some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(width: 24)
            }

            Text(title)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                option(label: "Sim", isOn: value == true, tint: .green) { select(true) }
                option(label: "Não", isOn: value == false, tint: .secondary) { select(false) }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(value == nil ? "Sem resposta" : (value == true ? "Sim" : "Não"))
    }

    private func select(_ newValue: Bool) {
        withAnimation(.snappy(duration: 0.18)) {
            value = (value == newValue) ? nil : newValue
        }
    }

    private func option(label: String, isOn: Bool, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isOn ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(isOn ? tint : Color(.secondarySystemBackground))
                )
        }
        .buttonStyle(.plain)
    }
}

private struct YesNoPickerPreviewHost: View {
    @State private var value: Bool?
    var body: some View { YesNoPicker(title: "Você se exercitou?", symbol: "figure.run", value: $value).padding() }
}

#Preview {
    YesNoPickerPreviewHost()
}
