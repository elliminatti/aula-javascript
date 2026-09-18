import Foundation

/// Chaves do `@AppStorage`, reunidas para não se espalharem pelas telas.
enum SettingsKey {
    static let reminderEnabled = "reminderEnabled"
    static let reminderHour = "reminderHour"
    static let reminderMinute = "reminderMinute"
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    static let statsPeriod = "statsPeriod"
}

enum SettingsDefault {
    static let reminderHour = 21
    static let reminderMinute = 0
}
