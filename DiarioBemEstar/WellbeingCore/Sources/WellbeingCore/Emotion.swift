import Foundation

/// Sentimento predominante do dia.
///
/// O `rawValue` é gravado no banco: nunca renomeie um caso existente sem
/// escrever uma migração — só o `label` (texto exibido) pode mudar livremente.
public enum Emotion: String, CaseIterable, Codable, Sendable, Identifiable {
    case alegria
    case gratidao
    case calma
    case amor
    case esperanca
    case orgulho
    case motivacao
    case ansiedade
    case estresse
    case tristeza
    case raiva
    case medo
    case cansaco
    case solidao
    case frustracao
    case tedio

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .alegria: return "Alegria"
        case .gratidao: return "Gratidão"
        case .calma: return "Calma"
        case .amor: return "Amor"
        case .esperanca: return "Esperança"
        case .orgulho: return "Orgulho"
        case .motivacao: return "Motivação"
        case .ansiedade: return "Ansiedade"
        case .estresse: return "Estresse"
        case .tristeza: return "Tristeza"
        case .raiva: return "Raiva"
        case .medo: return "Medo"
        case .cansaco: return "Cansaço"
        case .solidao: return "Solidão"
        case .frustracao: return "Frustração"
        case .tedio: return "Tédio"
        }
    }

    public var emoji: String {
        switch self {
        case .alegria: return "😄"
        case .gratidao: return "🙏"
        case .calma: return "😌"
        case .amor: return "🥰"
        case .esperanca: return "🌱"
        case .orgulho: return "💪"
        case .motivacao: return "🚀"
        case .ansiedade: return "😰"
        case .estresse: return "😖"
        case .tristeza: return "😔"
        case .raiva: return "😠"
        case .medo: return "😨"
        case .cansaco: return "🥱"
        case .solidao: return "🙍"
        case .frustracao: return "😤"
        case .tedio: return "😑"
        }
    }

    public var tone: EmotionTone {
        switch self {
        case .alegria, .gratidao, .calma, .amor, .esperanca, .orgulho, .motivacao:
            return .agradavel
        case .cansaco, .tedio:
            return .neutra
        case .ansiedade, .estresse, .tristeza, .raiva, .medo, .solidao, .frustracao:
            return .desagradavel
        }
    }

    /// Emoções agrupadas por tom, na ordem em que aparecem no formulário.
    public static func grouped() -> [EmotionGroup] {
        EmotionTone.allCases.map { tone in
            EmotionGroup(tone: tone, emotions: Emotion.allCases.filter { $0.tone == tone })
        }
    }
}

/// Um bloco de emoções do mesmo tom, pronto para virar seção na tela.
public struct EmotionGroup: Identifiable, Hashable, Sendable {
    public let tone: EmotionTone
    public let emotions: [Emotion]

    public var id: String { tone.rawValue }

    public init(tone: EmotionTone, emotions: [Emotion]) {
        self.tone = tone
        self.emotions = emotions
    }
}

public enum EmotionTone: String, CaseIterable, Codable, Sendable {
    case agradavel
    case neutra
    case desagradavel

    public var label: String {
        switch self {
        case .agradavel: return "Agradáveis"
        case .neutra: return "Neutras"
        case .desagradavel: return "Desafiadoras"
        }
    }
}

/// Sensação térmica registrada no dia.
public enum TemperatureFeel: String, CaseIterable, Codable, Sendable, Identifiable {
    case frio
    case ameno
    case calor

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .frio: return "Frio"
        case .ameno: return "Ameno"
        case .calor: return "Calor"
        }
    }

    public var emoji: String {
        switch self {
        case .frio: return "🥶"
        case .ameno: return "🌤️"
        case .calor: return "🥵"
        }
    }
}
