import Foundation

/// Formatação de datas em português, criada uma vez só.
enum AppFormatters {

    static let calendar = Calendar.current

    static let fullDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "EEEE, d 'de' MMMM"
        return formatter
    }()

    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "d 'de' MMM"
        return formatter
    }()

    static let monthTitle: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "MMMM 'de' yyyy"
        return formatter
    }()

    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static func relativeDayName(for date: Date, now: Date = Date()) -> String {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        if day == today { return "Hoje" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today), day == yesterday { return "Ontem" }
        return shortDate.string(from: day).capitalized
    }

    static func number(_ value: Double, decimals: Int = 1) -> String {
        String(format: "%.\(decimals)f", value)
    }

    static func signed(_ value: Double, decimals: Int = 1) -> String {
        (value >= 0 ? "+" : "") + number(value, decimals: decimals)
    }
}
