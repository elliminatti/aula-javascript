import Foundation

/// Dias fictícios para pré-visualizações do SwiftUI e para o botão
/// "preencher com dados de exemplo" dos ajustes.
///
/// O gerador é determinístico (semente fixa), então a mesma semente sempre
/// produz o mesmo histórico — o que também torna os testes reprodutíveis.
public enum SampleData {

    /// Gerador congruente linear simples: previsível de propósito.
    private struct Seeded {
        var state: UInt64

        mutating func next() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double((state >> 33) % 1_000_000) / 1_000_000
        }

        mutating func chance(_ probability: Double) -> Bool {
            next() < probability
        }

        mutating func pick<T>(_ options: [T]) -> T {
            options[Int(next() * Double(options.count)) % options.count]
        }
    }

    public static func generate(
        days: Int = 60,
        endingOn reference: Date = Date(),
        seed: UInt64 = 42,
        calendar: Calendar = .current
    ) -> [EntrySnapshot] {
        var random = Seeded(state: seed)
        var result: [EntrySnapshot] = []
        let lastDay = calendar.startOfDay(for: reference)

        for offset in stride(from: days - 1, through: 0, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: lastDay) else { continue }
            // Alguns dias ficam em branco de propósito: histórico real tem furos.
            if random.chance(0.12) { continue }

            let weekday = calendar.component(.weekday, from: day)
            let isWeekend = weekday == 1 || weekday == 7

            let slept = random.chance(isWeekend ? 0.8 : 0.55)
            let exercised = random.chance(isWeekend ? 0.45 : 0.35)
            let socialized = random.chance(isWeekend ? 0.75 : 0.45)
            let worked = isWeekend ? random.chance(0.15) : random.chance(0.9)
            let spiritual = random.chance(0.3)
            let sick = random.chance(0.08)
            let rained = random.chance(0.25)
            let temperature: TemperatureFeel = random.pick([.frio, .ameno, .ameno, .calor])

            // Sono, exercício e convívio empurram a nota para cima; doença, para baixo.
            var score = 5.5
            if slept { score += 1.1 }
            if exercised { score += 0.8 }
            if socialized { score += 0.9 }
            if spiritual { score += 0.4 }
            if sick { score -= 1.8 }
            if rained { score -= 0.2 }
            if worked && !isWeekend { score -= 0.3 }
            score += (random.next() - 0.5) * 2.2

            let mood = Int(score.rounded())
            let emotion = pickEmotion(mood: mood, random: &random)

            result.append(
                EntrySnapshot(
                    day: day,
                    mood: min(max(mood, 0), 10),
                    worked: worked,
                    exercised: exercised,
                    socialized: socialized,
                    sleptMoreThanSixHours: slept,
                    spiritualPractice: spiritual,
                    sick: sick,
                    rained: rained,
                    temperature: temperature,
                    emotion: emotion,
                    gratitudeItems: gratitudes(random: &random)
                )
            )
        }
        return result
    }

    private static func pickEmotion(mood: Int, random: inout Seeded) -> Emotion {
        if mood >= 8 { return random.pick([.alegria, .gratidao, .amor, .orgulho, .motivacao]) }
        if mood >= 6 { return random.pick([.calma, .esperanca, .alegria, .gratidao]) }
        if mood >= 4 { return random.pick([.cansaco, .tedio, .calma, .ansiedade]) }
        return random.pick([.tristeza, .ansiedade, .estresse, .frustracao, .solidao])
    }

    private static func gratitudes(random: inout Seeded) -> [String] {
        let pool = [
            "Café da manhã sem pressa",
            "Conversa longa com minha irmã",
            "O sol na janela da cozinha",
            "Meu corpo aguentou a corrida",
            "Trabalho entregue no prazo",
            "Música que apareceu no caminho",
            "Um abraço demorado",
            "Silêncio da madrugada",
            "Comida caseira",
            "Mensagem inesperada de um amigo",
            "Chuva batendo no telhado",
            "Ter uma cama quentinha",
            "Saúde para caminhar até o parque",
            "Risada com os colegas",
            "Livro que me fez esquecer do celular"
        ]
        var chosen: [String] = []
        while chosen.count < 3 {
            let item = random.pick(pool)
            if !chosen.contains(item) { chosen.append(item) }
        }
        // De vez em quando o usuário só escreve uma ou duas.
        if random.chance(0.15) { return Array(chosen.prefix(random.chance(0.5) ? 1 : 2)) }
        return chosen
    }
}
