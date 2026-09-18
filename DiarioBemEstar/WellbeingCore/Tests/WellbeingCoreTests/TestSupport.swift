import Foundation
@testable import WellbeingCore

/// Calendário fixo em UTC: os testes não podem depender do fuso da máquina.
enum TestSupport {
    static var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)!
    }

    /// Cria uma sequência de dias consecutivos com as notas informadas.
    static func entries(startingOn start: Date, moods: [Int]) -> [EntrySnapshot] {
        moods.enumerated().map { index, mood in
            EntrySnapshot(day: calendar.date(byAdding: .day, value: index, to: start)!, mood: mood)
        }
    }
}
