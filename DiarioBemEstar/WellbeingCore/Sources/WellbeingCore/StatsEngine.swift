import Foundation

/// Janela de tempo analisada na tela de estatísticas.
public enum StatsPeriod: String, CaseIterable, Codable, Sendable, Identifiable {
    case week
    case month
    case quarter
    case all

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .week: return "7 dias"
        case .month: return "30 dias"
        case .quarter: return "90 dias"
        case .all: return "Tudo"
        }
    }

    public var dayCount: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .all: return nil
        }
    }
}

/// Motor de análise: recebe os dias respondidos e devolve médias, correlações
/// e frases prontas para a interface.
///
/// Regra de ouro do arquivo: nada aqui inventa dado. Quando não há amostra
/// suficiente, o resultado diz isso em vez de estimar.
public struct StatsEngine {

    /// Mínimo de dias em cada lado da comparação (com e sem o fator).
    public static let minimumGroupSize = 3
    /// Mínimo de dias registrados para que o app arrisque qualquer leitura.
    public static let minimumDaysForInsights = 7

    /// Dias em ordem cronológica crescente.
    public let entries: [EntrySnapshot]
    public let calendar: Calendar

    public init(entries: [EntrySnapshot], calendar: Calendar = .current) {
        self.entries = entries.sorted { $0.day < $1.day }
        self.calendar = calendar
    }

    /// Recorta o motor para uma janela de tempo terminando em `reference`.
    public func limited(to period: StatsPeriod, reference: Date = Date()) -> StatsEngine {
        guard let days = period.dayCount,
              let cutoff = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: reference))
        else { return self }
        return StatsEngine(entries: entries.filter { $0.day >= cutoff }, calendar: calendar)
    }

    // MARK: - Resumo

    public var summary: WellbeingSummary {
        let moods = entries.map { Double($0.mood) }
        return WellbeingSummary(
            dayCount: entries.count,
            averageMood: Statistics.mean(moods),
            bestDay: entries.max { $0.mood < $1.mood },
            worstDay: entries.min { $0.mood < $1.mood },
            gratitudeCount: entries.reduce(0) { $0 + $1.gratitudeItems.count },
            daysWithCompleteGratitude: entries.filter { $0.hasCompleteGratitude }.count,
            firstDay: entries.first?.day,
            lastDay: entries.last?.day,
            weeklyTrend: weeklyTrend()
        )
    }

    /// Média dos 7 dias mais recentes menos a dos 7 anteriores.
    /// A referência é o último dia registrado, não "hoje", para que a tendência
    /// continue legível depois de alguns dias sem preencher.
    public func weeklyTrend() -> Double? {
        guard let last = entries.last?.day,
              let sevenDaysAgo = calendar.date(byAdding: .day, value: -6, to: last),
              let fourteenDaysAgo = calendar.date(byAdding: .day, value: -13, to: last)
        else { return nil }

        let recent = entries.filter { $0.day >= sevenDaysAgo }.map { Double($0.mood) }
        let previous = entries.filter { $0.day >= fourteenDaysAgo && $0.day < sevenDaysAgo }.map { Double($0.mood) }
        guard let recentMean = Statistics.mean(recent), let previousMean = Statistics.mean(previous) else { return nil }
        return recentMean - previousMean
    }

    /// Dias seguidos respondidos, contando de trás para frente a partir de hoje
    /// (ou de ontem, se o dia de hoje ainda não foi preenchido).
    public func currentStreak(asOf reference: Date = Date()) -> Int {
        let days = Set(entries.map { calendar.startOfDay(for: $0.day) })
        guard !days.isEmpty else { return 0 }

        let today = calendar.startOfDay(for: reference)
        var cursor = today
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                  days.contains(yesterday) else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    // MARK: - Séries para gráficos

    public func moodSeries() -> [DatedValue] {
        entries.map { DatedValue(day: $0.day, value: Double($0.mood)) }
    }

    /// Média móvel simples sobre os dias registrados (não sobre o calendário).
    public func movingAverage(window: Int = 7) -> [DatedValue] {
        guard window > 1, entries.count >= window else { return [] }
        var result: [DatedValue] = []
        for index in (window - 1)..<entries.count {
            let slice = entries[(index - window + 1)...index].map { Double($0.mood) }
            if let mean = Statistics.mean(slice) {
                result.append(DatedValue(day: entries[index].day, value: mean))
            }
        }
        return result
    }

    public func weekdayAverages() -> [WeekdayStat] {
        var buckets: [Int: [Double]] = [:]
        for entry in entries {
            let weekday = calendar.component(.weekday, from: entry.day)
            buckets[weekday, default: []].append(Double(entry.mood))
        }
        return (1...7).compactMap { weekday in
            guard let values = buckets[weekday], let mean = Statistics.mean(values) else { return nil }
            return WeekdayStat(weekday: weekday, count: values.count, averageMood: mean)
        }
    }

    public func emotionBreakdown() -> [EmotionStat] {
        var buckets: [Emotion: [Double]] = [:]
        for entry in entries {
            guard let emotion = entry.emotion else { continue }
            buckets[emotion, default: []].append(Double(entry.mood))
        }
        return buckets.compactMap { emotion, values in
            guard let mean = Statistics.mean(values) else { return nil }
            return EmotionStat(emotion: emotion, count: values.count, averageMood: mean)
        }
        .sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            return lhs.emotion.label < rhs.emotion.label
        }
    }

    // MARK: - Correlações

    /// Cruza cada fator com a nota do dia. Dias sem resposta para o fator são
    /// descartados daquele cruzamento (e só daquele).
    public func impacts(for factors: [Factor] = Factor.allCases) -> [FactorImpact] {
        factors.compactMap { impact(of: $0) }
    }

    public func impact(of factor: Factor) -> FactorImpact? {
        var flags: [Bool] = []
        var moods: [Double] = []
        var withValues: [Double] = []
        var withoutValues: [Double] = []

        for entry in entries {
            guard let value = entry.value(of: factor) else { continue }
            flags.append(value)
            moods.append(Double(entry.mood))
            if value {
                withValues.append(Double(entry.mood))
            } else {
                withoutValues.append(Double(entry.mood))
            }
        }

        guard !withValues.isEmpty, !withoutValues.isEmpty,
              let meanWith = Statistics.mean(withValues),
              let meanWithout = Statistics.mean(withoutValues) else { return nil }

        let correlation = Statistics.pointBiserial(flags: flags, values: moods) ?? 0
        return FactorImpact(
            factor: factor,
            meanWith: meanWith,
            meanWithout: meanWithout,
            countWith: withValues.count,
            countWithout: withoutValues.count,
            correlation: correlation,
            pValue: Statistics.twoSidedPValue(correlation: correlation, count: flags.count),
            effectSize: Statistics.cohensD(withValues, withoutValues)
        )
    }

    /// Pares de fatores em que os dois estavam presentes, comparados com todos
    /// os outros dias. Serve para achar combinações ("exercício + sono").
    public func combinationImpacts(
        among factors: [Factor] = Factor.actionable,
        minimumGroupSize: Int = StatsEngine.minimumGroupSize
    ) -> [CombinationImpact] {
        var results: [CombinationImpact] = []
        for (index, first) in factors.enumerated() {
            for second in factors.dropFirst(index + 1) {
                var both: [Double] = []
                var others: [Double] = []
                for entry in entries {
                    guard let a = entry.value(of: first), let b = entry.value(of: second) else { continue }
                    if a && b {
                        both.append(Double(entry.mood))
                    } else {
                        others.append(Double(entry.mood))
                    }
                }
                guard both.count >= minimumGroupSize, others.count >= minimumGroupSize,
                      let meanBoth = Statistics.mean(both), let meanOthers = Statistics.mean(others) else { continue }
                results.append(
                    CombinationImpact(
                        first: first,
                        second: second,
                        meanBoth: meanBoth,
                        meanOther: meanOthers,
                        countBoth: both.count,
                        countOther: others.count
                    )
                )
            }
        }
        return results.sorted { abs($0.difference) > abs($1.difference) }
    }

    // MARK: - Gratidão

    public func allGratitudeItems() -> [(day: Date, text: String)] {
        entries.reversed().flatMap { entry in
            entry.gratitudeItems.map { (entry.day, $0) }
        }
    }

    /// Palavras que mais aparecem nas gratidões — o "mural" do app.
    public func gratitudeThemes(limit: Int = 12, minimumOccurrences: Int = 2) -> [ThemeCount] {
        var counts: [String: Int] = [:]
        for entry in entries {
            // Uma palavra repetida no mesmo dia conta uma vez só, para que um
            // único dia prolixo não domine o ranking.
            var seenToday = Set<String>()
            for item in entry.gratitudeItems {
                for word in TextAnalysis.significantWords(in: item) where !seenToday.contains(word) {
                    seenToday.insert(word)
                    counts[word, default: 0] += 1
                }
            }
        }
        let ordered = counts
            .filter { $0.value >= minimumOccurrences }
            .map { ThemeCount(word: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.word < rhs.word
            }
            .prefix(limit)
        return Array(ordered)
    }

    // MARK: - Leituras em texto

    /// Frases curtas para a tela de estatísticas, das mais fortes para as mais fracas.
    public func insights(limit: Int = 6) -> [Insight] {
        guard entries.count >= StatsEngine.minimumDaysForInsights else {
            let faltam = StatsEngine.minimumDaysForInsights - entries.count
            return [
                Insight(
                    id: "needs-data",
                    title: "Ainda coletando",
                    message: faltam == 1
                        ? "Falta 1 dia registrado para o app começar a cruzar seus fatores com o seu bem-estar."
                        : "Faltam \(faltam) dias registrados para o app começar a cruzar seus fatores com o seu bem-estar.",
                    kind: .needsData,
                    factor: nil,
                    evidence: .insufficient
                )
            ]
        }

        var insights: [Insight] = []

        let ranked = impacts()
            .filter { $0.evidence > .insufficient }
            .sorted { rankingScore($0) > rankingScore($1) }

        for impact in ranked {
            let delta = abs(impact.difference)
            guard delta >= 0.3 else { continue }
            let pontos = Self.number(delta)
            let direction = impact.isFavorable ? "mais alto" : "mais baixo"
            let kind: Insight.Kind = impact.isFavorable ? .positive : .negative
            insights.append(
                Insight(
                    id: "factor-\(impact.factor.rawValue)",
                    title: impact.factor.label,
                    message: "Nos dias em que você \(impact.factor.phrase), seu bem-estar foi \(pontos) ponto\(delta > 1 ? "s" : "") \(direction) — média \(Self.number(impact.meanWith)) contra \(Self.number(impact.meanWithout)) (\(impact.countWith) e \(impact.countWithout) dias). \(Self.evidenceNote(impact))",
                    kind: kind,
                    factor: impact.factor,
                    evidence: impact.evidence
                )
            )
        }

        if let best = combinationImpacts().first, best.difference >= 0.5 {
            insights.append(
                Insight(
                    id: "combo-\(best.id)",
                    title: "\(best.first.label) + \(best.second.label)",
                    message: "Quando os dois aconteceram no mesmo dia, sua média foi \(Self.number(best.meanBoth)) — contra \(Self.number(best.meanOther)) nos demais dias (\(best.countBoth) dias com a dupla).",
                    kind: .positive,
                    factor: nil,
                    evidence: best.countBoth >= 5 ? .moderate : .emerging
                )
            )
        }

        let weekdays = weekdayAverages().filter { $0.count >= StatsEngine.minimumGroupSize }
        if let best = weekdays.max(by: { $0.averageMood < $1.averageMood }),
           let worst = weekdays.min(by: { $0.averageMood < $1.averageMood }),
           best.weekday != worst.weekday,
           best.averageMood - worst.averageMood >= 1 {
            insights.append(
                Insight(
                    id: "weekday",
                    title: "Ritmo da semana",
                    message: "Seus melhores dias costumam ser \(Self.weekdayName(best.weekday)) (média \(Self.number(best.averageMood))) e os mais pesados, \(Self.weekdayName(worst.weekday)) (média \(Self.number(worst.averageMood))).",
                    kind: .neutral,
                    factor: nil,
                    evidence: .emerging
                )
            )
        }

        return Array(insights.prefix(limit))
    }

    /// Ordena por evidência e depois por tamanho do efeito.
    private func rankingScore(_ impact: FactorImpact) -> Double {
        Double(impact.evidence.rawValue) * 10 + abs(impact.difference)
    }

    private static func evidenceNote(_ impact: FactorImpact) -> String {
        switch impact.evidence {
        case .strong: return "Padrão forte nos seus dados."
        case .moderate: return "Padrão consistente até agora."
        case .emerging: return "Ainda é um indício: pode ser coincidência."
        case .insufficient: return "Poucos dias para concluir algo."
        }
    }

    public static func number(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    public static func weekdayName(_ weekday: Int) -> String {
        let names = ["", "domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]
        guard weekday >= 1 && weekday <= 7 else { return "?" }
        return names[weekday]
    }
}
