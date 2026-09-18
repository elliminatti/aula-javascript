import SwiftUI
import SwiftData

/// Aba principal: o questionário do dia de hoje.
struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \DailyEntry.day, order: .reverse) private var entries: [DailyEntry]

    @State private var showsCelebration = false
    @State private var showsGratitudeWarning = false

    private var calendar: Calendar { Calendar.current }
    private var today: Date { calendar.startOfDay(for: Date()) }

    private var todayEntry: DailyEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: today) }
    }

    private var streak: Int {
        StatsEngine(entries: entries.map(\.snapshot), calendar: calendar).currentStreak()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header

                    if let entry = todayEntry {
                        EntryFormView(entry: entry)
                        finishButton(for: entry)
                    } else {
                        startCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Hoje")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .alert("Faltam gratidões", isPresented: $showsGratitudeWarning) {
                Button("Vou escrever agora", role: .cancel) {}
                Button("Salvar assim mesmo") { celebrate() }
            } message: {
                Text("Essa é a parte mais importante do dia. Que tal completar as três antes de fechar?")
            }
            .sheet(isPresented: $showsCelebration) {
                if let entry = todayEntry {
                    CelebrationView(entry: entry, streak: streak)
                        .presentationDetents([.medium, .large])
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(AppFormatters.fullDate.string(from: today).capitalized)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                if let entry = todayEntry {
                    Text("\(entry.answeredCount) de \(DailyEntry.questionCount) perguntas respondidas")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Ainda não registrado")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if streak > 0 {
                Label("\(streak)", systemImage: "flame.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.orange.opacity(0.15)))
                    .accessibilityLabel("\(streak) dias seguidos registrados")
            }
        }
        .padding(.top, 8)
    }

    private var startCard: some View {
        VStack(spacing: 16) {
            Text("🌤️").font(.system(size: 52))
            Text("Como foi o seu dia?")
                .font(.system(.title2, design: .rounded, weight: .bold))
            Text("Um questionário curto e três gratidões. Leva dois minutos.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                startToday()
            } label: {
                Text("Registrar meu dia")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func finishButton(for entry: DailyEntry) -> some View {
        Button {
            if entry.hasCompleteGratitude {
                celebrate()
            } else {
                showsGratitudeWarning = true
            }
        } label: {
            Text("Concluir o dia")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding(.top, 4)
    }

    private func startToday() {
        // Só criamos o registro quando o usuário decide preencher: um dia
        // criado por engano viraria uma nota "5" que ninguém deu.
        guard todayEntry == nil else { return }
        let entry = DailyEntry(day: today)
        context.insert(entry)
        try? context.save()
    }

    private func celebrate() {
        todayEntry?.touch()
        try? context.save()
        showsCelebration = true
    }
}

/// Fecho do dia: mostra a nota, as gratidões e a sequência.
struct CelebrationView: View {
    @Environment(\.dismiss) private var dismiss
    let entry: DailyEntry
    let streak: Int

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(MoodPalette.emoji(for: entry.moodScore))
                    .font(.system(size: 64))
                    .padding(.top, 28)

                Text("Dia registrado")
                    .font(.system(.title, design: .rounded, weight: .bold))

                Text("\(MoodPalette.label(for: entry.moodScore)) · nota \(entry.moodScore) de 10")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if !entry.gratitudeItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Hoje você agradeceu por")
                            .font(.headline)
                        ForEach(Array(entry.gratitudeItems.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "heart.fill")
                                    .font(.footnote)
                                    .foregroundStyle(.pink)
                                    .padding(.top, 3)
                                Text(item)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                if streak > 1 {
                    Label("\(streak) dias seguidos", systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                }

                Button("Fechar") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.top, 6)
            }
            .padding(24)
        }
    }
}

#Preview {
    TodayView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
}
