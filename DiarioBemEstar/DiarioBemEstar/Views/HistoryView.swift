import SwiftUI
import SwiftData

/// Todos os dias registrados, do mais recente para o mais antigo.
struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \DailyEntry.day, order: .reverse) private var entries: [DailyEntry]

    @State private var showsDayPicker = false
    @State private var pickedDate = Date()

    private var calendar: Calendar { Calendar.current }

    private struct MonthSection: Identifiable {
        let id: Date
        let title: String
        let entries: [DailyEntry]
    }

    private var sections: [MonthSection] {
        let groups = Dictionary(grouping: entries) { entry -> Date in
            let components = calendar.dateComponents([.year, .month], from: entry.day)
            return calendar.date(from: components) ?? entry.day
        }
        return groups.keys.sorted(by: >).map { month in
            MonthSection(
                id: month,
                title: AppFormatters.monthTitle.string(from: month).capitalized,
                entries: (groups[month] ?? []).sorted { $0.day > $1.day }
            )
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView(
                        "Nenhum dia registrado",
                        systemImage: "calendar",
                        description: Text("Responda o questionário de hoje na aba Hoje. O histórico aparece aqui.")
                    )
                } else {
                    List {
                        ForEach(sections) { section in
                            Section(section.title) {
                                ForEach(section.entries) { entry in
                                    NavigationLink {
                                        EntryDetailView(entry: entry)
                                    } label: {
                                        EntryRow(entry: entry)
                                    }
                                }
                                .onDelete { offsets in
                                    delete(offsets, in: section)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Histórico")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        pickedDate = calendar.startOfDay(for: Date())
                        showsDayPicker = true
                    } label: {
                        Label("Registrar outro dia", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showsDayPicker) {
                addDaySheet
                    .presentationDetents([.medium])
            }
        }
    }

    private var addDaySheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                DatePicker(
                    "Dia",
                    selection: $pickedDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)

                if existingEntry(for: pickedDate) != nil {
                    Label("Esse dia já está registrado.", systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Button("Criar registro") {
                    createEntry(for: pickedDate)
                    showsDayPicker = false
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(existingEntry(for: pickedDate) != nil)

                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Registrar outro dia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { showsDayPicker = false }
                }
            }
        }
    }

    private func existingEntry(for date: Date) -> DailyEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: date) }
    }

    private func createEntry(for date: Date) {
        guard existingEntry(for: date) == nil else { return }
        context.insert(DailyEntry(day: calendar.startOfDay(for: date)))
        try? context.save()
    }

    private func delete(_ offsets: IndexSet, in section: MonthSection) {
        for index in offsets {
            context.delete(section.entries[index])
        }
        try? context.save()
    }
}

/// Linha do histórico: nota, emoção e a primeira gratidão do dia.
struct EntryRow: View {
    let entry: DailyEntry

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text("\(entry.moodScore)")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 42, height: 42)
            .background(Circle().fill(MoodPalette.color(for: entry.moodScore)))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(AppFormatters.relativeDayName(for: entry.day))
                        .font(.subheadline.weight(.semibold))
                    if let emotion = entry.emotion {
                        Text(emotion.emoji)
                            .accessibilityLabel(emotion.label)
                    }
                }
                if let first = entry.gratitudeItems.first {
                    Text(first)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Sem gratidões escritas")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            if entry.hasCompleteGratitude {
                Image(systemName: "heart.fill")
                    .font(.footnote)
                    .foregroundStyle(.pink)
                    .accessibilityLabel("Três gratidões escritas")
            }
        }
        .padding(.vertical, 4)
    }
}

/// Edição de um dia do histórico.
struct EntryDetailView: View {
    @Bindable var entry: DailyEntry

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                EntryFormView(entry: entry)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(AppFormatters.shortDate.string(from: entry.day).capitalized)
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
}
