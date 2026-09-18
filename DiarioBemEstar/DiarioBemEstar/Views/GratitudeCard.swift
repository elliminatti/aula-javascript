import SwiftUI

/// O coração do app: as três gratidões do dia.
struct GratitudeCard: View {
    @Bindable var entry: DailyEntry
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case one, two, three
    }

    /// Sugestões que giram conforme o dia, para não virar paisagem.
    private static let hints: [[String]] = [
        ["Alguém que apareceu hoje", "Algo do seu corpo que funcionou", "Uma coisa pequena e boba"],
        ["Um lugar onde você esteve", "Algo que você aprendeu", "Um alívio que chegou"],
        ["Uma comida, um cheiro, um som", "Alguém que você ajudou", "Algo que deu certo"],
        ["Uma dificuldade que passou", "Uma pessoa distante", "Um detalhe da sua casa"],
        ["Algo que te fez rir", "Uma escolha sua", "Algo que ainda existe"]
    ]

    private var hints: [String] {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: entry.day) ?? 1
        return Self.hints[dayOfYear % Self.hints.count]
    }

    private var filledCount: Int { entry.gratitudeItems.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: "heart.text.square.fill")
                    .font(.title2)
                    .foregroundStyle(.pink)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Três gratidões de hoje")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                    Text("O ponto alto do dia. Vale o que for pequeno.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            field(number: 1, text: $entry.gratitudeOne, hint: hints[0], focus: .one)
            field(number: 2, text: $entry.gratitudeTwo, hint: hints[1], focus: .two)
            field(number: 3, text: $entry.gratitudeThree, hint: hints[2], focus: .three)

            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index < filledCount ? Color.pink : Color.pink.opacity(0.18))
                        .frame(height: 5)
                }
            }
            .animation(.snappy, value: filledCount)

            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.pink.opacity(0.16), Color.orange.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.pink.opacity(0.25), lineWidth: 1)
        )
    }

    private var statusText: String {
        switch filledCount {
        case 0: return "Comece por qualquer uma. Não precisa ser grandioso."
        case 1: return "Boa. Faltam duas."
        case 2: return "Quase lá: falta uma."
        default: return "Três gratidões registradas hoje. 💛"
        }
    }

    private func field(number: Int, text: Binding<String>, hint: String, focus: Field) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(.footnote, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(text.wrappedValue.isEmpty ? Color.pink.opacity(0.35) : Color.pink))

            TextField(hint, text: text, axis: .vertical)
                .lineLimit(1...4)
                .focused($focusedField, equals: focus)
                .submitLabel(.next)
                .textInputAutocapitalization(.sentences)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(.systemBackground).opacity(0.75))
                )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Gratidão \(number)")
    }
}
