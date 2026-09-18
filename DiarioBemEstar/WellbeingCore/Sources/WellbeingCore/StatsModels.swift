import Foundation

/// Quanto se pode confiar em um cruzamento, dado o tamanho da amostra e o valor-p.
public enum EvidenceLevel: Int, Codable, Sendable, Comparable {
    /// Poucos dias registrados de um dos lados — ainda não dá para comparar.
    case insufficient = 0
    /// Diferença visível, mas que ainda pode ser acaso.
    case emerging = 1
    /// Padrão consistente.
    case moderate = 2
    /// Padrão forte e improvável de ser acaso nesta amostra.
    case strong = 3

    public static func < (lhs: EvidenceLevel, rhs: EvidenceLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var label: String {
        switch self {
        case .insufficient: return "Dados insuficientes"
        case .emerging: return "Indício inicial"
        case .moderate: return "Padrão consistente"
        case .strong: return "Padrão forte"
        }
    }
}

/// Resultado do cruzamento de um fator com o nível de bem-estar.
public struct FactorImpact: Codable, Hashable, Sendable, Identifiable {
    public let factor: Factor
    /// Média de bem-estar nos dias em que o fator estava presente.
    public let meanWith: Double
    /// Média de bem-estar nos dias em que o fator estava ausente.
    public let meanWithout: Double
    public let countWith: Int
    public let countWithout: Int
    /// Correlação ponto-bisserial entre o fator e a nota do dia (-1 a 1).
    public let correlation: Double
    /// Probabilidade de ver uma correlação tão forte quanto esta por acaso.
    public let pValue: Double?
    public let effectSize: Double?

    public var id: String { factor.rawValue }

    /// Quantos pontos (de 0 a 10) o fator acompanha, para mais ou para menos.
    public var difference: Double { meanWith - meanWithout }

    public var sampleSize: Int { countWith + countWithout }

    public init(
        factor: Factor,
        meanWith: Double,
        meanWithout: Double,
        countWith: Int,
        countWithout: Int,
        correlation: Double,
        pValue: Double?,
        effectSize: Double?
    ) {
        self.factor = factor
        self.meanWith = meanWith
        self.meanWithout = meanWithout
        self.countWith = countWith
        self.countWithout = countWithout
        self.correlation = correlation
        self.pValue = pValue
        self.effectSize = effectSize
    }

    /// Classificação conservadora: exige amostra mínima dos dois lados antes de
    /// olhar para o valor-p, para não transformar 2 dias em "descoberta".
    public var evidence: EvidenceLevel {
        guard countWith >= StatsEngine.minimumGroupSize,
              countWithout >= StatsEngine.minimumGroupSize else { return .insufficient }
        guard let p = pValue else { return .insufficient }
        if p < 0.01 && abs(difference) >= 0.5 { return .strong }
        if p < 0.05 && abs(difference) >= 0.3 { return .moderate }
        if p < 0.20 { return .emerging }
        return .emerging
    }

    public var isFavorable: Bool { difference >= 0 }
}

/// Cruzamento de dois fatores ao mesmo tempo (ex.: exercício + sono).
public struct CombinationImpact: Codable, Hashable, Sendable, Identifiable {
    public let first: Factor
    public let second: Factor
    public let meanBoth: Double
    public let meanOther: Double
    public let countBoth: Int
    public let countOther: Int

    public var id: String { "\(first.rawValue)+\(second.rawValue)" }
    public var difference: Double { meanBoth - meanOther }

    public init(first: Factor, second: Factor, meanBoth: Double, meanOther: Double, countBoth: Int, countOther: Int) {
        self.first = first
        self.second = second
        self.meanBoth = meanBoth
        self.meanOther = meanOther
        self.countBoth = countBoth
        self.countOther = countOther
    }
}

public struct EmotionStat: Codable, Hashable, Sendable, Identifiable {
    public let emotion: Emotion
    public let count: Int
    public let averageMood: Double

    public var id: String { emotion.rawValue }

    public init(emotion: Emotion, count: Int, averageMood: Double) {
        self.emotion = emotion
        self.count = count
        self.averageMood = averageMood
    }
}

public struct WeekdayStat: Codable, Hashable, Sendable, Identifiable {
    /// 1 = domingo, seguindo a convenção de `Calendar`.
    public let weekday: Int
    public let count: Int
    public let averageMood: Double

    public var id: Int { weekday }

    public init(weekday: Int, count: Int, averageMood: Double) {
        self.weekday = weekday
        self.count = count
        self.averageMood = averageMood
    }

    public var shortName: String {
        let names = ["", "Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"]
        guard weekday >= 1 && weekday <= 7 else { return "?" }
        return names[weekday]
    }
}

public struct DatedValue: Codable, Hashable, Sendable, Identifiable {
    public let day: Date
    public let value: Double

    public var id: Date { day }

    public init(day: Date, value: Double) {
        self.day = day
        self.value = value
    }
}

public struct ThemeCount: Codable, Hashable, Sendable, Identifiable {
    public let word: String
    public let count: Int

    public var id: String { word }

    public init(word: String, count: Int) {
        self.word = word
        self.count = count
    }
}

/// Frase pronta para a tela de estatísticas.
public struct Insight: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: String, Codable, Sendable {
        case positive
        case negative
        case neutral
        case needsData
    }

    public let id: String
    public let title: String
    public let message: String
    public let kind: Kind
    public let factor: Factor?
    public let evidence: EvidenceLevel

    public init(id: String, title: String, message: String, kind: Kind, factor: Factor?, evidence: EvidenceLevel) {
        self.id = id
        self.title = title
        self.message = message
        self.kind = kind
        self.factor = factor
        self.evidence = evidence
    }
}

/// Números do topo da tela de estatísticas.
public struct WellbeingSummary: Codable, Hashable, Sendable {
    public let dayCount: Int
    public let averageMood: Double?
    public let bestDay: EntrySnapshot?
    public let worstDay: EntrySnapshot?
    public let gratitudeCount: Int
    public let daysWithCompleteGratitude: Int
    public let firstDay: Date?
    public let lastDay: Date?
    /// Média dos últimos 7 dias menos a dos 7 anteriores. `nil` sem dados nos dois blocos.
    public let weeklyTrend: Double?

    public init(
        dayCount: Int,
        averageMood: Double?,
        bestDay: EntrySnapshot?,
        worstDay: EntrySnapshot?,
        gratitudeCount: Int,
        daysWithCompleteGratitude: Int,
        firstDay: Date?,
        lastDay: Date?,
        weeklyTrend: Double?
    ) {
        self.dayCount = dayCount
        self.averageMood = averageMood
        self.bestDay = bestDay
        self.worstDay = worstDay
        self.gratitudeCount = gratitudeCount
        self.daysWithCompleteGratitude = daysWithCompleteGratitude
        self.firstDay = firstDay
        self.lastDay = lastDay
        self.weeklyTrend = weeklyTrend
    }
}
