import SwiftUI
import SwiftData
import UserNotifications

enum AppTab: Hashable {
    case today
    case history
    case gratitude
    case stats
    case settings
}

struct RootView: View {
    @AppStorage(SettingsKey.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var selectedTab: AppTab = .today
    @State private var notifications = NotificationManager.shared

    /// Precisa viver enquanto o app viver: é o delegate do centro de notificações.
    @State private var notificationDelegate = NotificationDelegate()

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Hoje", systemImage: "sun.max.fill", value: AppTab.today) {
                TodayView()
            }
            Tab("Histórico", systemImage: "calendar", value: AppTab.history) {
                HistoryView()
            }
            Tab("Gratidão", systemImage: "heart.fill", value: AppTab.gratitude) {
                GratitudeWallView()
            }
            Tab("Estatísticas", systemImage: "chart.xyaxis.line", value: AppTab.stats) {
                StatsView()
            }
            Tab("Ajustes", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsView()
            }
        }
        .environment(notifications)
        .task {
            UNUserNotificationCenterShim.setDelegate(notificationDelegate)
            await notifications.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: .didTapDailyReminder)) { _ in
            selectedTab = .today
        }
        .sheet(isPresented: Binding(get: { !hasCompletedOnboarding }, set: { if !$0 { hasCompletedOnboarding = true } })) {
            OnboardingView {
                hasCompletedOnboarding = true
            }
            .interactiveDismissDisabled()
        }
    }
}

/// Pequeno invólucro para manter o `import UserNotifications` fora das telas.
enum UNUserNotificationCenterShim {
    static func setDelegate(_ delegate: NotificationDelegate) {
        UNUserNotificationCenter.current().delegate = delegate
    }
}

#Preview {
    RootView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
}
