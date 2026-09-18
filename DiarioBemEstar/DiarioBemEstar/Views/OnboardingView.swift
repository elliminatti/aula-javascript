import SwiftUI

/// Primeira abertura: explica o app e oferece o lembrete diário.
struct OnboardingView: View {
    @Environment(NotificationManager.self) private var notifications
    @AppStorage(SettingsKey.reminderEnabled) private var reminderEnabled = false
    @AppStorage(SettingsKey.reminderHour) private var reminderHour = SettingsDefault.reminderHour
    @AppStorage(SettingsKey.reminderMinute) private var reminderMinute = SettingsDefault.reminderMinute

    @State private var reminderTime = Calendar.current.date(
        from: DateComponents(hour: SettingsDefault.reminderHour, minute: SettingsDefault.reminderMinute)
    ) ?? Date()
    @State private var isWorking = false

    let onFinish: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Diário do Bem-Estar")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("Dois minutos por dia para entender o que realmente muda o seu humor.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        feature(
                            symbol: "slider.horizontal.3",
                            title: "Um questionário curto",
                            detail: "Nota de 0 a 10, sono, exercício, convívio, clima, saúde e prática espiritual."
                        )
                        feature(
                            symbol: "heart.text.square.fill",
                            title: "Três gratidões por dia",
                            detail: "O ponto alto do app: escrever o que valeu a pena, mesmo nos dias difíceis."
                        )
                        feature(
                            symbol: "chart.xyaxis.line",
                            title: "Estatísticas honestas",
                            detail: "O app cruza seus fatores com o seu bem-estar — e avisa quando ainda não há dados suficientes."
                        )
                        feature(
                            symbol: "lock.fill",
                            title: "Tudo fica no seu iPhone",
                            detail: "Sem conta, sem servidor, sem internet."
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Lembrete diário")
                            .font(.headline)
                        DatePicker("Horário", selection: $reminderTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.compact)
                        Text("Você pode mudar o horário ou desligar o lembrete a qualquer momento nos Ajustes.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    VStack(spacing: 12) {
                        Button {
                            Task { await activateReminder() }
                        } label: {
                            Text("Ativar lembrete e começar")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(isWorking)

                        Button("Começar sem lembrete") {
                            reminderEnabled = false
                            onFinish()
                        }
                        .disabled(isWorking)
                    }
                }
                .padding(24)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func feature(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 30)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func activateReminder() async {
        isWorking = true
        defer { isWorking = false }

        let granted = await notifications.requestAuthorization()
        let components = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        reminderHour = components.hour ?? SettingsDefault.reminderHour
        reminderMinute = components.minute ?? SettingsDefault.reminderMinute

        if granted {
            let scheduled = await notifications.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
            reminderEnabled = scheduled
        } else {
            // Sem permissão o app segue funcionando; só não avisa.
            reminderEnabled = false
        }
        onFinish()
    }
}

#Preview {
    OnboardingView {}
        .environment(NotificationManager.shared)
}
