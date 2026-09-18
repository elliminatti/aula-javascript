import XCTest
@testable import WellbeingCore

final class StatsEngineTests: XCTestCase {

    private let calendar = TestSupport.calendar

    private func engine(_ entries: [EntrySnapshot]) -> StatsEngine {
        StatsEngine(entries: entries, calendar: calendar)
    }

    // MARK: - Resumo

    func testSummaryOnEmptyHistory() {
        let summary = engine([]).summary
        XCTAssertEqual(summary.dayCount, 0)
        XCTAssertNil(summary.averageMood)
        XCTAssertNil(summary.bestDay)
        XCTAssertNil(summary.weeklyTrend)
        XCTAssertEqual(summary.gratitudeCount, 0)
    }

    func testSummaryCountsGratitudes() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 7, gratitudeItems: ["café", "sol", "   "]),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 9, gratitudeItems: ["a", "b", "c"])
        ]
        let summary = engine(entries).summary
        XCTAssertEqual(summary.dayCount, 2)
        XCTAssertEqual(summary.averageMood!, 8, accuracy: 1e-12)
        XCTAssertEqual(summary.gratitudeCount, 5, "gratidões em branco não contam")
        XCTAssertEqual(summary.daysWithCompleteGratitude, 1)
        XCTAssertEqual(summary.bestDay?.mood, 9)
        XCTAssertEqual(summary.worstDay?.mood, 7)
    }

    func testEntriesAreSortedChronologically() {
        let later = EntrySnapshot(day: TestSupport.day(2026, 3, 10), mood: 5)
        let earlier = EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 8)
        XCTAssertEqual(engine([later, earlier]).entries.first?.day, earlier.day)
    }

    func testWeeklyTrendComparesLastSevenDaysWithPreviousSeven() {
        // 7 dias com nota 4, seguidos de 7 dias com nota 8.
        let moods = Array(repeating: 4, count: 7) + Array(repeating: 8, count: 7)
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 1), moods: moods)
        XCTAssertEqual(engine(entries).weeklyTrend()!, 4, accuracy: 1e-12)
    }

    // MARK: - Sequência de dias

    func testStreakCountsConsecutiveDaysEndingToday() {
        let today = TestSupport.day(2026, 3, 10)
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 8), moods: [5, 6, 7])
        XCTAssertEqual(engine(entries).currentStreak(asOf: today), 3)
    }

    func testStreakToleratesTodayNotAnsweredYet() {
        let today = TestSupport.day(2026, 3, 10)
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 8), moods: [5, 6])
        XCTAssertEqual(engine(entries).currentStreak(asOf: today), 2, "ontem ainda vale como sequência viva")
    }

    func testStreakBreaksAfterTwoMissedDays() {
        let today = TestSupport.day(2026, 3, 10)
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 5), moods: [5, 6, 7])
        XCTAssertEqual(engine(entries).currentStreak(asOf: today), 0)
    }

    func testStreakIgnoresGapsBeforeTheCurrentRun() {
        let today = TestSupport.day(2026, 3, 10)
        var entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 9), moods: [6, 7])
        entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 9))
        XCTAssertEqual(engine(entries).currentStreak(asOf: today), 2)
    }

    // MARK: - Correlações

    private func factorEntries() -> [EntrySnapshot] {
        // 5 dias com exercício (notas altas) e 5 sem (notas baixas).
        let withExercise = [8, 9, 7, 8, 9]
        let withoutExercise = [4, 5, 3, 5, 4]
        var entries: [EntrySnapshot] = []
        for (index, mood) in withExercise.enumerated() {
            entries.append(
                EntrySnapshot(day: TestSupport.day(2026, 3, index + 1), mood: mood, exercised: true)
            )
        }
        for (index, mood) in withoutExercise.enumerated() {
            entries.append(
                EntrySnapshot(day: TestSupport.day(2026, 3, index + 6), mood: mood, exercised: false)
            )
        }
        return entries
    }

    func testImpactSeparatesGroupsAndRanksCorrelation() {
        let impact = engine(factorEntries()).impact(of: .exercise)!
        XCTAssertEqual(impact.countWith, 5)
        XCTAssertEqual(impact.countWithout, 5)
        XCTAssertEqual(impact.meanWith, 8.2, accuracy: 1e-12)
        XCTAssertEqual(impact.meanWithout, 4.2, accuracy: 1e-12)
        XCTAssertEqual(impact.difference, 4, accuracy: 1e-12)
        XCTAssertGreaterThan(impact.correlation, 0.9)
        XCTAssertLessThan(impact.pValue!, 0.001)
        XCTAssertEqual(impact.evidence, .strong)
        XCTAssertTrue(impact.isFavorable)
    }

    func testUnansweredQuestionsAreExcludedFromTheirFactorOnly() {
        var entries = factorEntries()
        // Dia com nota altíssima, mas sem resposta sobre exercício.
        entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, 20), mood: 10, socialized: true))

        let exercise = engine(entries).impact(of: .exercise)!
        XCTAssertEqual(exercise.sampleSize, 10, "o dia sem resposta não entra no cruzamento de exercício")
        XCTAssertEqual(exercise.meanWith, 8.2, accuracy: 1e-12)

        XCTAssertNil(engine(entries).impact(of: .social), "um único lado preenchido não permite comparação")
    }

    func testImpactIsNilWhenOneSideIsMissing() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 8, exercised: true),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 9, exercised: true)
        ]
        XCTAssertNil(engine(entries).impact(of: .exercise))
    }

    func testEvidenceIsInsufficientWithTinyGroups() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 9, exercised: true),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 9, exercised: true),
            EntrySnapshot(day: TestSupport.day(2026, 3, 3), mood: 2, exercised: false),
            EntrySnapshot(day: TestSupport.day(2026, 3, 4), mood: 2, exercised: false)
        ]
        let impact = engine(entries).impact(of: .exercise)!
        XCTAssertEqual(impact.evidence, .insufficient, "2 dias de cada lado não sustentam conclusão")
    }

    func testNegativeFactorIsReportedAsUnfavorable() {
        var entries: [EntrySnapshot] = []
        for (index, mood) in [3, 2, 4, 3].enumerated() {
            entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, index + 1), mood: mood, sick: true))
        }
        for (index, mood) in [8, 7, 9, 8].enumerated() {
            entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, index + 5), mood: mood, sick: false))
        }
        let impact = engine(entries).impact(of: .sick)!
        XCTAssertFalse(impact.isFavorable)
        XCTAssertLessThan(impact.difference, 0)
        XCTAssertLessThan(impact.correlation, 0)
    }

    func testTemperatureIsSplitIntoColdAndHeatFactors() {
        var entries: [EntrySnapshot] = []
        for (index, temperature) in [TemperatureFeel.frio, .frio, .frio, .calor, .calor, .calor].enumerated() {
            entries.append(
                EntrySnapshot(
                    day: TestSupport.day(2026, 3, index + 1),
                    mood: temperature == .frio ? 4 : 8,
                    temperature: temperature
                )
            )
        }
        let cold = engine(entries).impact(of: .cold)!
        XCTAssertEqual(cold.countWith, 3)
        XCTAssertEqual(cold.meanWith, 4, accuracy: 1e-12)
        let heat = engine(entries).impact(of: .heat)!
        XCTAssertEqual(heat.meanWith, 8, accuracy: 1e-12)
    }

    func testGratitudeItselfIsAFactor() {
        var entries: [EntrySnapshot] = []
        for (index, mood) in [8, 9, 8, 9].enumerated() {
            entries.append(
                EntrySnapshot(day: TestSupport.day(2026, 3, index + 1), mood: mood, gratitudeItems: ["algo bom"])
            )
        }
        for (index, mood) in [5, 4, 5, 6].enumerated() {
            entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, index + 5), mood: mood))
        }
        let impact = engine(entries).impact(of: .gratitude)!
        XCTAssertEqual(impact.countWith, 4)
        XCTAssertEqual(impact.countWithout, 4)
        XCTAssertGreaterThan(impact.difference, 2)
    }

    func testCombinationImpactsRequireMinimumSample() {
        var entries: [EntrySnapshot] = []
        for index in 0..<4 {
            entries.append(
                EntrySnapshot(
                    day: TestSupport.day(2026, 3, index + 1),
                    mood: 9,
                    exercised: true,
                    sleptMoreThanSixHours: true
                )
            )
        }
        for index in 0..<4 {
            entries.append(
                EntrySnapshot(
                    day: TestSupport.day(2026, 3, index + 5),
                    mood: 4,
                    exercised: false,
                    sleptMoreThanSixHours: false
                )
            )
        }
        let combos = engine(entries).combinationImpacts()
        let pair = combos.first { ($0.first == .exercise && $0.second == .sleep) || ($0.first == .sleep && $0.second == .exercise) }
        XCTAssertNotNil(pair)
        XCTAssertEqual(pair!.meanBoth, 9, accuracy: 1e-12)
        XCTAssertEqual(pair!.meanOther, 4, accuracy: 1e-12)

        XCTAssertTrue(engine(Array(entries.prefix(3))).combinationImpacts().isEmpty)
    }

    // MARK: - Séries

    func testMovingAverageUsesWindowOfRecordedDays() {
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 1), moods: [2, 4, 6, 8])
        let average = engine(entries).movingAverage(window: 2)
        XCTAssertEqual(average.count, 3)
        XCTAssertEqual(average.first!.value, 3, accuracy: 1e-12)
        XCTAssertEqual(average.last!.value, 7, accuracy: 1e-12)
        XCTAssertTrue(engine(entries).movingAverage(window: 10).isEmpty)
    }

    func testWeekdayAverages() {
        // 2026-03-02 é uma segunda-feira.
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 2), moods: [10, 2, 2, 2, 2, 2, 2])
        let stats = engine(entries).weekdayAverages()
        XCTAssertEqual(stats.count, 7)
        let monday = stats.first { $0.weekday == 2 }!
        XCTAssertEqual(monday.averageMood, 10, accuracy: 1e-12)
        XCTAssertEqual(monday.shortName, "Seg")
    }

    func testEmotionBreakdownSortsByFrequency() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 8, emotion: .alegria),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 6, emotion: .alegria),
            EntrySnapshot(day: TestSupport.day(2026, 3, 3), mood: 3, emotion: .ansiedade),
            EntrySnapshot(day: TestSupport.day(2026, 3, 4), mood: 5)
        ]
        let breakdown = engine(entries).emotionBreakdown()
        XCTAssertEqual(breakdown.count, 2, "dias sem emoção escolhida ficam de fora")
        XCTAssertEqual(breakdown.first?.emotion, .alegria)
        XCTAssertEqual(breakdown.first?.count, 2)
        XCTAssertEqual(breakdown.first?.averageMood, 7)
    }

    func testLimitedToPeriodKeepsOnlyRecentDays() {
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 1), moods: Array(repeating: 5, count: 30))
        let lastWeek = engine(entries).limited(to: .week, reference: TestSupport.day(2026, 3, 30))
        XCTAssertEqual(lastWeek.entries.count, 7)
        XCTAssertEqual(lastWeek.entries.first?.day, TestSupport.day(2026, 3, 24))
        XCTAssertEqual(engine(entries).limited(to: .all).entries.count, 30)
    }

    // MARK: - Gratidão e textos

    func testGratitudeThemesIgnoreStopwordsAccentsAndRepetitionInTheSameDay() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 7, gratitudeItems: ["Saúde da minha família", "saude de novo"]),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 8, gratitudeItems: ["Minha saúde"]),
            EntrySnapshot(day: TestSupport.day(2026, 3, 3), mood: 8, gratitudeItems: ["O café da manhã"])
        ]
        let themes = engine(entries).gratitudeThemes(minimumOccurrences: 2)
        XCTAssertEqual(themes.first?.word, "saude")
        XCTAssertEqual(themes.first?.count, 2, "repetir a palavra no mesmo dia conta uma vez")
        XCTAssertFalse(themes.contains { $0.word == "minha" }, "stopwords não viram tema")
    }

    func testAllGratitudeItemsAreListedNewestFirst() {
        let entries = [
            EntrySnapshot(day: TestSupport.day(2026, 3, 1), mood: 7, gratitudeItems: ["antigo"]),
            EntrySnapshot(day: TestSupport.day(2026, 3, 2), mood: 7, gratitudeItems: ["recente"])
        ]
        let items = engine(entries).allGratitudeItems()
        XCTAssertEqual(items.map(\.text), ["recente", "antigo"])
    }

    func testInsightsAskForMoreDataBeforeSevenDays() {
        let entries = TestSupport.entries(startingOn: TestSupport.day(2026, 3, 1), moods: [5, 6, 7])
        let insights = engine(entries).insights()
        XCTAssertEqual(insights.count, 1)
        XCTAssertEqual(insights.first?.kind, .needsData)
        XCTAssertTrue(insights.first!.message.contains("4 dias"))
    }

    func testInsightsDescribeTheStrongestFactorFirst() {
        var entries = factorEntries()
        entries.append(EntrySnapshot(day: TestSupport.day(2026, 3, 15), mood: 6, exercised: true))
        let insights = engine(entries).insights()
        XCTAssertFalse(insights.isEmpty)
        XCTAssertEqual(insights.first?.factor, .exercise)
        XCTAssertEqual(insights.first?.kind, .positive)
        XCTAssertTrue(insights.first!.message.contains("se exercitou"))
    }

    // MARK: - Dados de exemplo

    func testSampleDataIsDeterministicAndWithinRange() {
        let first = SampleData.generate(days: 40, endingOn: TestSupport.day(2026, 3, 30), seed: 7, calendar: calendar)
        let second = SampleData.generate(days: 40, endingOn: TestSupport.day(2026, 3, 30), seed: 7, calendar: calendar)
        XCTAssertEqual(first, second)
        XCTAssertFalse(first.isEmpty)
        XCTAssertLessThanOrEqual(first.count, 40)
        XCTAssertTrue(first.allSatisfy { (0...10).contains($0.mood) })
        XCTAssertTrue(first.allSatisfy { !$0.gratitudeItems.isEmpty })
        XCTAssertEqual(Set(first.map(\.day)).count, first.count, "um registro por dia")
    }

    func testSampleDataProducesReadableStatistics() {
        let entries = SampleData.generate(days: 90, endingOn: TestSupport.day(2026, 3, 30), seed: 42, calendar: calendar)
        let stats = StatsEngine(entries: entries, calendar: calendar)
        let sleep = stats.impact(of: .sleep)
        XCTAssertNotNil(sleep)
        XCTAssertGreaterThan(sleep!.difference, 0, "o gerador embute sono como fator positivo")
        XCTAssertFalse(stats.insights().isEmpty)
    }
}
