import Foundation

/// Extração das palavras que valem contagem nas gratidões.
public enum TextAnalysis {

    /// Palavras muito comuns em português, que não dizem nada sobre o tema.
    public static let stopwords: Set<String> = [
        "para", "pela", "pelo", "pelas", "pelos", "como", "mais", "meu", "minha", "meus", "minhas",
        "que", "com", "sem", "por", "das", "dos", "uma", "uns", "umas", "num", "numa",
        "este", "esta", "esse", "essa", "isso", "aquele", "aquela", "aquilo", "hoje", "ontem",
        "muito", "muita", "muitos", "muitas", "todo", "toda", "todos", "todas", "cada",
        "sou", "estou", "tenho", "fui", "foi", "ter", "sido", "sendo", "ser", "estar",
        "grato", "grata", "gratidao", "gratidão", "agradeco", "agradeço", "agradecido", "agradecida",
        "dia", "dias", "vez", "vezes", "coisa", "coisas", "gente", "ainda", "mesmo", "mesma",
        "quando", "onde", "porque", "entao", "então", "bem", "bom", "boa", "sempre", "nunca",
        "depois", "antes", "durante", "sobre", "entre", "aqui", "ali", "tudo", "nada", "algo",
        "consegui", "conseguir", "poder", "pude", "fazer", "feito", "dar", "deu", "ficar", "ficou"
    ]

    /// Palavras com pelo menos 4 letras, sem acento e sem pontuação, fora da lista de stopwords.
    ///
    /// A normalização remove acentos para que "saúde" e "saude" contem juntas.
    public static func significantWords(in text: String) -> [String] {
        let normalized = normalize(text)
        return normalized
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
            .filter { $0.count >= 4 && !stopwords.contains($0) }
    }

    public static func normalize(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
    }
}
