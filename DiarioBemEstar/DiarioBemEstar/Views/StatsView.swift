import SwiftUI
import SwiftData
import Charts

/// Estatísticas: o que os seus dias dizem sobre o seu bem-estar.
struct StatsView: View {
    @Query(sort: \DailyEntry.day, order: .reverse) private var entries: [DailyEntry]
    @AppStorage(SettingsKey.statsPeriod) private var periodRaw = StatsPeriod.month.rawValue

    private var period: StatsPeriod {
        StatsPeriod(rawValue: periodRaw) ?? .month
    }

    private var engine: StatsEngine {
        StatsEngine(entries: entries.map(\.snapshot)).limited(to: period)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    periodPicker

                    let stats = engine
                    let summary = stats.summary

                    if summary.dayCount == 0 {
                        ContentUnavailableView(
                            "Sem dados nesse período",
                            systemImage: "chart.xyaxis.line",
                            description: Text("Registre alguns dias para o app começar a cruzar seus fatores com o seu bem-estar.")
                        )
                        .padding(.top, 40)
                    } else {
                        summaryGrid(summary)
                        moodChart(stats)
                        insightsCard(stats)
                        impactsCard(stats)
                        combinationsCard(stats)
                        weekdayCard(stats)
                        emotionsCard(stats)
                        methodNote
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Estatísticas")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Período

    private var periodPicker: some View {
        Picker("Período", selection: $periodRaw) {
            ForEach(StatsPeriod.allCases) { option in
                Text(option.label).tag(option.rawValue)
            }
        }
        .pickerStyle(.segmented)
        .padding(.top, 8)
    }

    // MARK: - Resumo

    private func summaryGrid(_ summary: WellbeingSummary) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statTile(
                title: "Média do período",
                value: summary.averageMood.map { AppFormatters.number($0) } ?? "—",
                caption: "de 0 a 10",
                tint: MoodPalette.color(for: Int((summary.averageMood ?? 5).rounded()))
            )
            statTile(
                title: "Dias registrados",
                value: "\(summary.dayCount)",
                caption: summary.dayCount == 1 ? "dia" : "dias",
                tint: .blue
            )
            statTile(
                title: "Sequência atual",
                value: "\(StatsEngine(entries: entries.map(\.snapshot)).currentStreak())",
                caption: "dias seguidos",
                tint: .orange
            )
            statTile(
                title: "Tendência semanal",
                value: summary.weeklyTrend.map { AppFormatters.signed($0) } ?? "—",
                caption: "últimos 7 dias vs. 7 anteriores",
                tint: (summary.weeklyTrend ?? 0) >= 0 ? .green : .red
            )
        }
    }

    private func statTile(title: String, value: String, caption: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(tint)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Gráfico principal

    private func moodChart(_ engine: StatsEngine) -> some View {
        SectionCard(
            title: "Seu bem-estar dia a dia",
            symbol: "waveform.path.ecg",
            footnote: "A linha clara é a média móvel de 7 dias registrados."
        ) {
            let series = engine.moodSeries()
            let average = engine.movingAverage(window: 7)

            Chart {
                ForEach(series) { point in
                    LineMark(
                        x: .value("Dia", point.day),
                        y: .value("Nota", point.value),
                        series: .value("Série", "Nota do dia")
                    )
                    .foregroundStyle(Color.accentColor)
                    .interpolationMethod(.monotone)

                    PointMark(
                        x: .value("Dia", point.day),
                        y: .value("Nota", point.value)
                    )
                    .foregroundStyle(MoodPalette.color(for: Int(point.value.rounded())))
                    .symbolSize(28)
                }

                ForEach(average) { point in
                    LineMark(
                        x: .value("Dia", point.day),
                        y: .value("Nota", point.value),
                        series: .value("Série", "Média de 7 dias")
                    )
                    .foregroundStyle(Color.secondary.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 3]))
                }
            }
            .chartYScale(domain: 0...10)
            .chartYAxis {
                AxisMarks(values: [0.0, 2.0, 4.0, 6.0, 8.0, 10.0])
            }
            .frame(height: 220)
        }
    }

    // MARK: - Leituras

    private func insightsCard(_ engine: StatsEngine) -> some View {
        SectionCard(title: "O que os seus dias dizem", symbol: "lightbulb.fill") {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(engine.insights()) { insight in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: symbol(for: insight.kind))
                            .foregroundStyle(color(for: insight.kind))
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(insight.title)
                                .font(.subheadline.weight(.semibold))
                            Text(insight.message)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func symbol(for kind: Insight.Kind) -> String {
        switch kind {
        case .positive: return "arrow.up.right.circle.fill"
        case .negative: return "arrow.down.right.circle.fill"
        case .neutral: return "circle.lefthalf.filled"
        case .needsData: return "hourglass"
        }
    }

    private func color(for kind: Insight.Kind) -> Color {
        switch kind {
        case .positive: return .green
        case .negative: return .red
        case .neutral: return .blue
        case .needsData: return .secondary
        }
    }

    // MARK: - Fatores

    private func impactsCard(_ engine: StatsEngine) -> some View {
        let impacts = engine.impacts().sorted { abs($0.difference) > abs($1.difference) }
        let scale = impacts.map { abs($0.difference) }.max() ?? 1

        return SectionCard(
            title: "O que mexe com o seu bem-estar",
            symbol: "arrow.left.arrow.right",
            footnote: "Diferença entre a média dos dias com e sem cada fator."
        ) {
            if impacts.isEmpty {
                Text("Ainda não há dias suficientes com e sem cada fator para comparar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 4) {
                    ForEach(impacts) { impact in
                        FactorImpactRow(impact: impact, scale: scale)
                        if impact.id != impacts.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func combinationsCard(_ engine: StatsEngine) -> some View {
        let combos = Array(engine.combinationImpacts().prefix(3))
        return Group {
            if !combos.isEmpty {
                SectionCard(
                    title: "Combinações",
                    symbol: "square.stack.3d.up.fill",
                    footnote: "Dias em que os dois fatores aconteceram juntos, comparados com todos os outros."
                ) {
                    VStack(spacing: 12) {
                        ForEach(combos) { combo in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(combo.first.label) + \(combo.second.label)")
                                        .font(.subheadline.weight(.semibold))
                                    Text("\(AppFormatters.number(combo.meanBoth)) contra \(AppFormatters.number(combo.meanOther)) · \(combo.countBoth) dias")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(AppFormatters.signed(combo.difference))
                                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                                    .foregroundStyle(combo.difference >= 0 ? .green : .red)
                            }
                        }
                    }
                }
            }
        }
    }

    private func weekdayCard(_ engine: StatsEngine) -> some View {
        let stats = engine.weekdayAverages()
        return Group {
            if stats.count >= 3 {
                SectionCard(title: "Ritmo da semana", symbol: "calendar") {
                    Chart(stats) { stat in
                        BarMark(
                            x: .value("Dia", stat.shortName),
                            y: .value("Média", stat.averageMood)
                        )
                        .foregroundStyle(MoodPalette.color(for: Int(stat.averageMood.rounded())))
                        .cornerRadius(6)
                        .annotation(position: .top) {
                            Text(AppFormatters.number(stat.averageMood))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .chartYScale(domain: 0...10)
                    .frame(height: 180)
                }
            }
        }
    }

    private func emotionsCard(_ engine: StatsEngine) -> some View {
        let stats = Array(engine.emotionBreakdown().prefix(6))
        return Group {
            if !stats.isEmpty {
                SectionCard(
                    title: "Sentimentos que predominaram",
                    symbol: "face.smiling",
                    footnote: "Quantas vezes cada um apareceu e a média de bem-estar nesses dias."
                ) {
                    VStack(spacing: 10) {
                        ForEach(stats) { stat in
                            HStack {
                                Text(stat.emotion.emoji)
                                Text(stat.emotion.label)
                                    .font(.subheadline)
                                Spacer()
                                Text("\(stat.count)×")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(AppFormatters.number(stat.averageMood))
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .foregroundStyle(MoodPalette.color(for: Int(stat.averageMood.rounded())))
                                    .frame(width: 42, alignment: .trailing)
                            }
                        }
                    }
                }
            }
        }
    }

    private var methodNote: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Como ler isso", systemImage: "info.circle")
                .font(.caption.weight(.semibold))
            Text("""
            O app compara a média das suas notas nos dias com e sem cada fator, e calcula a correlação e o valor-p (a chance de ver esse padrão por acaso). Um fator só é classificado acima de "dados insuficientes" quando há pelo menos \(StatsEngine.minimumGroupSize) dias de cada lado.

            Correlação não é causa: o app mostra o que anda junto nos seus dias, não o que provoca o quê. E isso não substitui acompanhamento profissional.
            """)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(.secondarySystemBackground)))
    }
}

#Preview {
    StatsView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
}
