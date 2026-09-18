import SwiftUI

/// Escala de 0 a 10 — a pergunta central do questionário.
struct MoodPicker: View {
    @Binding var score: Int

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Text(MoodPalette.emoji(for: score))
                    .font(.system(size: 44))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(score) de 10")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text(MoodPalette.label(for: score))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 5) {
                ForEach(0...10, id: \.self) { value in
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { score = value }
                    } label: {
                        Text("\(value)")
                            .font(.system(.footnote, design: .rounded, weight: .semibold))
                            .foregroundStyle(value == score ? .white : .primary)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(value == score ? MoodPalette.color(for: value) : Color(.secondarySystemBackground))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Nota \(value)")
                    .accessibilityAddTraits(value == score ? [.isSelected] : [])
                }
            }

            HStack {
                Text("Nada bem")
                Spacer()
                Text("Muito bem")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}

private struct MoodPickerPreviewHost: View {
    @State private var score = 7
    var body: some View { MoodPicker(score: $score).padding() }
}

#Preview {
    MoodPickerPreviewHost()
}
