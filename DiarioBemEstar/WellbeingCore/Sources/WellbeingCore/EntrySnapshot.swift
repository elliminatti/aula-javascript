import Foundation

/// Retrato imutável de um dia respondido, usado pelo motor de estatística.
///
/// O app guarda os dias em SwiftData (`DailyEntry`); aqui trabalhamos com uma
/// cópia simples de valor, sem dependência de framework, para manter a análise
/// testável e independente da camada de persistência.
public struct EntrySnapshot: Codable, Hashable, Sendable, Identifiable {
    /// Início do dia (00:00 no fuso local) — é a identidade do registro.
    public var day: Date
    /// Como o usuário se sentiu, de 0 a 10.
    public var mood: Int

    /// Respostas de sim/não. `nil` significa "não respondido" e é ignorado nas
    /// correlações, em vez de virar um "não" que nunca foi dito.
    public var worked: Bool?
    public var exercised: Bool?
    public var socialized: Bool?
    public var sleptMoreThanSixHours: Bool?
    public var spiritualPractice: Bool?
    public var sick: Bool?
    public var rained: Bool?

    public var temperature: TemperatureFeel?
    public var emotion: Emotion?

    /// As três gratidões do dia, já sem entradas vazias.
    public var gratitudeItems: [String]

    public var id: Date { day }

    public init(
        day: Date,
        mood: Int,
        worked: Bool? = nil,
        exercised: Bool? = nil,
        socialized: Bool? = nil,
        sleptMoreThanSixHours: Bool? = nil,
        spiritualPractice: Bool? = nil,
        sick: Bool? = nil,
        rained: Bool? = nil,
        temperature: TemperatureFeel? = nil,
        emotion: Emotion? = nil,
        gratitudeItems: [String] = []
    ) {
        self.day = day
        self.mood = min(max(mood, 0), 10)
        self.worked = worked
        self.exercised = exercised
        self.socialized = socialized
        self.sleptMoreThanSixHours = sleptMoreThanSixHours
        self.spiritualPractice = spiritualPractice
        self.sick = sick
        self.rained = rained
        self.temperature = temperature
        self.emotion = emotion
        self.gratitudeItems = gratitudeItems
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// Valor booleano do fator neste dia, ou `nil` quando a pergunta ficou sem resposta.
    public func value(of factor: Factor) -> Bool? {
        switch factor {
        case .sleep: return sleptMoreThanSixHours
        case .exercise: return exercised
        case .social: return socialized
        case .work: return worked
        case .spiritual: return spiritualPractice
        case .sick: return sick
        case .rain: return rained
        case .cold: return temperature.map { $0 == .frio }
        case .heat: return temperature.map { $0 == .calor }
        case .gratitude: return !gratitudeItems.isEmpty
        }
    }

    public var hasCompleteGratitude: Bool { gratitudeItems.count >= 3 }
}

/// Fatores que o app cruza com o nível de bem-estar.
public enum Factor: String, CaseIterable, Codable, Sendable, Identifiable {
    case sleep
    case exercise
    case social
    case work
    case spiritual
    case sick
    case rain
    case cold
    case heat
    case gratitude

    public var id: String { rawValue }

    /// Nome curto do fator (usado em gráficos).
    public var label: String {
        switch self {
        case .sleep: return "Dormir +6h"
        case .exercise: return "Exercício"
        case .social: return "Convívio"
        case .work: return "Trabalho"
        case .spiritual: return "Prática espiritual"
        case .sick: return "Doente"
        case .rain: return "Chuva"
        case .cold: return "Frio"
        case .heat: return "Calor"
        case .gratitude: return "Gratidão escrita"
        }
    }

    /// Como o fator é dito dentro de uma frase: "nos dias em que você ...".
    public var phrase: String {
        switch self {
        case .sleep: return "dormiu mais de 6 horas"
        case .exercise: return "se exercitou"
        case .social: return "falou com amigos ou familiares"
        case .work: return "trabalhou"
        case .spiritual: return "fez alguma prática espiritual"
        case .sick: return "estava doente"
        case .rain: return "choveu"
        case .cold: return "fez frio"
        case .heat: return "fez calor"
        case .gratitude: return "escreveu suas gratidões"
        }
    }

    public var symbolName: String {
        switch self {
        case .sleep: return "moon.zzz.fill"
        case .exercise: return "figure.run"
        case .social: return "person.2.fill"
        case .work: return "briefcase.fill"
        case .spiritual: return "sparkles"
        case .sick: return "thermometer.medium"
        case .rain: return "cloud.rain.fill"
        case .cold: return "snowflake"
        case .heat: return "sun.max.fill"
        case .gratitude: return "heart.text.square.fill"
        }
    }

    /// Fatores sob controle do usuário — os que rendem conselho acionável.
    public static var actionable: [Factor] { [.sleep, .exercise, .social, .spiritual, .gratitude, .work] }

    /// Fatores de contexto, que o usuário só observa.
    public static var contextual: [Factor] { [.sick, .rain, .cold, .heat] }
}
