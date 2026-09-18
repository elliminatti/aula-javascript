import Foundation
import SwiftData

/// Um dia respondido no questionário.
///
/// Guardamos as respostas de sim/não como `Bool?` de propósito: `nil` quer dizer
/// "o usuário não respondeu", e é diferente de "não". As estatísticas ignoram o
/// que ficou em branco em vez de inventar um "não".
@Model
final class DailyEntry {

    /// Início do dia (00:00 local). É único: um registro por data.
    @Attribute(.unique) var day: Date

    /// Como o usuário se sentiu, de 0 a 10.
    var moodScore: Int

    var worked: Bool?
    var exercised: Bool?
    var socialized: Bool?
    var sleptMoreThanSixHours: Bool?
    var spiritualPractice: Bool?
    var sick: Bool?
    var rained: Bool?

    /// `rawValue` de `TemperatureFeel`.
    var temperatureRaw: String?
    /// `rawValue` de `Emotion`.
    var emotionRaw: String?

    var gratitudeOne: String
    var gratitudeTwo: String
    var gratitudeThree: String

    var notes: String

    var createdAt: Date
    var updatedAt: Date

    init(
        day: Date,
        moodScore: Int = 5,
        worked: Bool? = nil,
        exercised: Bool? = nil,
        socialized: Bool? = nil,
        sleptMoreThanSixHours: Bool? = nil,
        spiritualPractice: Bool? = nil,
        sick: Bool? = nil,
        rained: Bool? = nil,
        temperatureRaw: String? = nil,
        emotionRaw: String? = nil,
        gratitudeOne: String = "",
        gratitudeTwo: String = "",
        gratitudeThree: String = "",
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.day = day
        self.moodScore = moodScore
        self.worked = worked
        self.exercised = exercised
        self.socialized = socialized
        self.sleptMoreThanSixHours = sleptMoreThanSixHours
        self.spiritualPractice = spiritualPractice
        self.sick = sick
        self.rained = rained
        self.temperatureRaw = temperatureRaw
        self.emotionRaw = emotionRaw
        self.gratitudeOne = gratitudeOne
        self.gratitudeTwo = gratitudeTwo
        self.gratitudeThree = gratitudeThree
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension DailyEntry {

    var emotion: Emotion? {
        get { emotionRaw.flatMap(Emotion.init(rawValue:)) }
        set { emotionRaw = newValue?.rawValue }
    }

    var temperature: TemperatureFeel? {
        get { temperatureRaw.flatMap(TemperatureFeel.init(rawValue:)) }
        set { temperatureRaw = newValue?.rawValue }
    }

    /// As gratidões escritas, sem espaços sobrando e sem campos vazios.
    var gratitudeItems: [String] {
        [gratitudeOne, gratitudeTwo, gratitudeThree]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var hasCompleteGratitude: Bool { gratitudeItems.count >= 3 }

    /// Quantas perguntas do dia já foram respondidas (a nota conta como respondida).
    var answeredCount: Int {
        var total = 1
        let flags: [Bool?] = [worked, exercised, socialized, sleptMoreThanSixHours, spiritualPractice, sick, rained]
        total += flags.filter { $0 != nil }.count
        if temperatureRaw != nil { total += 1 }
        if emotionRaw != nil { total += 1 }
        total += gratitudeItems.count
        return total
    }

    /// Total de perguntas do questionário (nota + 7 sim/não + clima + emoção + 3 gratidões).
    static let questionCount = 1 + 7 + 1 + 1 + 3

    var completionRatio: Double {
        min(Double(answeredCount) / Double(Self.questionCount), 1)
    }

    /// Cópia de valor usada pelo motor de estatística.
    var snapshot: EntrySnapshot {
        EntrySnapshot(
            day: day,
            mood: moodScore,
            worked: worked,
            exercised: exercised,
            socialized: socialized,
            sleptMoreThanSixHours: sleptMoreThanSixHours,
            spiritualPractice: spiritualPractice,
            sick: sick,
            rained: rained,
            temperature: temperature,
            emotion: emotion,
            gratitudeItems: gratitudeItems
        )
    }

    func touch() { updatedAt = Date() }

    /// Cria um registro a partir de um dia de exemplo.
    convenience init(snapshot: EntrySnapshot) {
        self.init(
            day: snapshot.day,
            moodScore: snapshot.mood,
            worked: snapshot.worked,
            exercised: snapshot.exercised,
            socialized: snapshot.socialized,
            sleptMoreThanSixHours: snapshot.sleptMoreThanSixHours,
            spiritualPractice: snapshot.spiritualPractice,
            sick: snapshot.sick,
            rained: snapshot.rained,
            temperatureRaw: snapshot.temperature?.rawValue,
            emotionRaw: snapshot.emotion?.rawValue,
            gratitudeOne: snapshot.gratitudeItems.count > 0 ? snapshot.gratitudeItems[0] : "",
            gratitudeTwo: snapshot.gratitudeItems.count > 1 ? snapshot.gratitudeItems[1] : "",
            gratitudeThree: snapshot.gratitudeItems.count > 2 ? snapshot.gratitudeItems[2] : ""
        )
    }
}
