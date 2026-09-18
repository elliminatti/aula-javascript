import SwiftUI
import SwiftData

/// O questionário de um dia. É a mesma tela usada para hoje e para editar
/// qualquer dia do histórico.
struct EntryFormView: View {
    @Bindable var entry: DailyEntry

    var body: some View {
        VStack(spacing: 18) {
            SectionCard(title: "Como você está se sentindo?", symbol: "gauge.with.dots.needle.50percent") {
                MoodPicker(score: $entry.moodScore)
            }

            GratitudeCard(entry: entry)

            SectionCard(title: "O seu dia", symbol: "checklist") {
                VStack(spacing: 2) {
                    ForEach(Array(Self.dayQuestions.enumerated()), id: \.element.id) { index, question in
                        if index > 0 {
                            Divider()
                        }
                        YesNoPicker(
                            title: question.title,
                            symbol: question.symbol,
                            value: binding(for: question)
                        )
                    }
                }
            }

            SectionCard(
                title: "Sentimento predominante",
                symbol: "face.smiling",
                footnote: "Escolha um. Toque de novo para desmarcar."
            ) {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Emotion.grouped()) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.tone.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ChipGrid(items: group.emotions) { emotion in
                                ChoiceChip(
                                    label: emotion.label,
                                    emoji: emotion.emoji,
                                    isSelected: entry.emotion == emotion,
                                    tint: tint(for: group.tone)
                                ) {
                                    withAnimation(.snappy(duration: 0.18)) {
                                        entry.emotion = (entry.emotion == emotion) ? nil : emotion
                                    }
                                }
                            }
                        }
                    }
                }
            }

            SectionCard(title: "Como estava o tempo?", symbol: "cloud.sun.fill") {
                VStack(alignment: .leading, spacing: 14) {
                    YesNoPicker(title: "Choveu?", symbol: "cloud.rain.fill", value: $entry.rained)
                    Divider()
                    Text("Sensação térmica")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ChipGrid(items: TemperatureFeel.allCases) { feel in
                        ChoiceChip(
                            label: feel.label,
                            emoji: feel.emoji,
                            isSelected: entry.temperature == feel,
                            tint: .blue
                        ) {
                            withAnimation(.snappy(duration: 0.18)) {
                                entry.temperature = (entry.temperature == feel) ? nil : feel
                            }
                        }
                    }
                }
            }

            SectionCard(title: "Mais alguma coisa?", symbol: "text.alignleft") {
                TextField("Uma anotação livre sobre o dia (opcional)", text: $entry.notes, axis: .vertical)
                    .lineLimit(2...6)
                    .textInputAutocapitalization(.sentences)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                    )
            }
        }
        .onDisappear { entry.touch() }
    }

    /// Uma pergunta de sim/não do bloco "O seu dia".
    private struct DayQuestion: Identifiable {
        let id: String
        let title: String
        let symbol: String
        let keyPath: ReferenceWritableKeyPath<DailyEntry, Bool?>
    }

    private static let dayQuestions: [DayQuestion] = [
        DayQuestion(id: "work", title: "Você trabalhou?", symbol: "briefcase.fill", keyPath: \.worked),
        DayQuestion(id: "exercise", title: "Fez exercício?", symbol: "figure.run", keyPath: \.exercised),
        DayQuestion(id: "social", title: "Falou com amigos ou familiares?", symbol: "person.2.fill", keyPath: \.socialized),
        DayQuestion(id: "sleep", title: "Dormiu mais de 6 horas?", symbol: "moon.zzz.fill", keyPath: \.sleptMoreThanSixHours),
        DayQuestion(id: "spiritual", title: "Fez alguma prática espiritual?", symbol: "sparkles", keyPath: \.spiritualPractice),
        DayQuestion(id: "sick", title: "Está doente?", symbol: "thermometer.medium", keyPath: \.sick)
    ]

    private func binding(for question: DayQuestion) -> Binding<Bool?> {
        Binding(
            get: { entry[keyPath: question.keyPath] },
            set: { entry[keyPath: question.keyPath] = $0 }
        )
    }

    private func tint(for tone: EmotionTone) -> Color {
        switch tone {
        case .agradavel: return .green
        case .neutra: return .gray
        case .desagradavel: return .indigo
        }
    }
}
