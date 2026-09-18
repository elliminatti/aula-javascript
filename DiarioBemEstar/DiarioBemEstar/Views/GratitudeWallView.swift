import SwiftUI
import SwiftData

/// O mural: tudo o que o usuário já agradeceu, junto.
struct GratitudeWallView: View {
    @Query(sort: \DailyEntry.day, order: .reverse) private var entries: [DailyEntry]
    @State private var searchText = ""
    @State private var highlight: GratitudeItem?

    struct GratitudeItem: Identifiable, Hashable {
        let id: String
        let day: Date
        let text: String
    }

    private var allItems: [GratitudeItem] {
        entries.flatMap { entry in
            entry.gratitudeItems.enumerated().map { index, text in
                GratitudeItem(id: "\(entry.day.timeIntervalSince1970)-\(index)", day: entry.day, text: text)
            }
        }
    }

    private var filteredItems: [GratitudeItem] {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else { return allItems }
        let needle = TextAnalysis.normalize(searchText)
        return allItems.filter { TextAnalysis.normalize($0.text).contains(needle) }
    }

    private var themes: [ThemeCount] {
        StatsEngine(entries: entries.map(\.snapshot)).gratitudeThemes(limit: 10)
    }

    var body: some View {
        NavigationStack {
            Group {
                if allItems.isEmpty {
                    ContentUnavailableView(
                        "Seu mural está vazio",
                        systemImage: "heart.text.square",
                        description: Text("As três gratidões que você escrever todo dia aparecem aqui, juntas.")
                    )
                } else {
                    List {
                        if searchText.isEmpty {
                            if let highlight {
                                Section {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text("Lembrete de gratidão")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                        Text(highlight.text)
                                            .font(.system(.title3, design: .serif))
                                        Text(AppFormatters.relativeDayName(for: highlight.day))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Button("Sortear outra") { drawHighlight() }
                                            .font(.footnote)
                                            .buttonStyle(.borderless)
                                    }
                                    .padding(.vertical, 8)
                                }
                            }

                            if !themes.isEmpty {
                                Section("O que mais se repete") {
                                    ChipGrid(items: themes) { theme in
                                        ChoiceChip(
                                            label: "\(theme.word) · \(theme.count)",
                                            isSelected: false,
                                            tint: .pink
                                        ) {
                                            searchText = theme.word
                                        }
                                    }
                                    .padding(.vertical, 6)
                                }
                            }
                        }

                        Section(sectionTitle) {
                            ForEach(filteredItems) { item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.text)
                                    Text(AppFormatters.relativeDayName(for: item.day))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Gratidão")
            .searchable(text: $searchText, prompt: "Buscar nas gratidões")
            .task {
                if highlight == nil { drawHighlight() }
            }
        }
    }

    private var sectionTitle: String {
        let total = filteredItems.count
        if !searchText.isEmpty {
            return total == 1 ? "1 resultado" : "\(total) resultados"
        }
        return total == 1 ? "1 gratidão registrada" : "\(total) gratidões registradas"
    }

    private func drawHighlight() {
        highlight = allItems.randomElement()
    }
}

#Preview {
    GratitudeWallView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
}
