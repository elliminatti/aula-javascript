import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(NotificationManager.self) private var notifications
    @Query(sort: \DailyEntry.day, order: .reverse) private var entries: [DailyEntry]

    @AppStorage(SettingsKey.reminderEnabled) private var reminderEnabled = false
    @AppStorage(SettingsKey.reminderHour) private var reminderHour = SettingsDefault.reminderHour
    @AppStorage(SettingsKey.reminderMinute) private var reminderMinute = SettingsDefault.reminderMinute

    @State private var reminderTime = Date()
    @State private var exportFile: ExportFile?
    @State private var showsDeleteConfirmation = false
    @State private var showsSampleConfirmation = false
    @State private var statusMessage: String?

    private struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    var body: some View {
        NavigationStack {
            Form {
                reminderSection
                dataSection
                aboutSection
            }
            .navigationTitle("Ajustes")
            .task {
                reminderTime = Self.date(hour: reminderHour, minute: reminderMinute)
                await notifications.refresh()
            }
            .sheet(item: $exportFile) { file in
                ShareSheet(items: [file.url])
            }
            .confirmationDialog(
                "Apagar todo o histórico?",
                isPresented: $showsDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Apagar tudo", role: .destructive) { deleteEverything() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Todos os \(entries.count) dias registrados serão removidos deste iPhone. Não dá para desfazer.")
            }
            .confirmationDialog(
                "Preencher com dados de exemplo?",
                isPresented: $showsSampleConfirmation,
                titleVisibility: .visible
            ) {
                Button("Criar 60 dias de exemplo") { insertSampleData() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Cria dias fictícios nas datas ainda vazias, só para você ver as estatísticas funcionando.")
            }
        }
    }

    // MARK: - Lembrete

    private var reminderSection: some View {
        Section {
            Toggle("Lembrete diário", isOn: Binding(
                get: { reminderEnabled },
                set: { newValue in Task { await setReminder(enabled: newValue) } }
            ))

            DatePicker("Horário", selection: $reminderTime, displayedComponents: .hourAndMinute)
                .disabled(!reminderEnabled)
                .onChange(of: reminderTime) { _, newValue in
                    Task { await updateReminderTime(newValue) }
                }

            if notifications.isDenied {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Notificações bloqueadas", systemImage: "bell.slash.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("O iPhone está bloqueando as notificações do app. Libere em Ajustes para receber o lembrete.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Abrir Ajustes do iPhone") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.footnote)
                }
            } else if reminderEnabled, let next = notifications.nextReminderDate {
                LabeledContent("Próximo lembrete") {
                    Text(AppFormatters.relativeDayName(for: next) + ", " + AppFormatters.time.string(from: next))
                }
                .font(.footnote)
            }

            Button("Enviar notificação de teste") {
                Task {
                    let sent = await notifications.sendTestNotification()
                    statusMessage = sent
                        ? "Notificação de teste chega em 5 segundos."
                        : "Não foi possível enviar: verifique a permissão de notificações."
                }
            }
            .disabled(!notifications.isAuthorized)

            if let statusMessage {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Lembrete")
        } footer: {
            Text("O lembrete é agendado pelo próprio iPhone e funciona sem internet.")
        }
    }

    private func setReminder(enabled: Bool) async {
        if enabled {
            if !notifications.isAuthorized {
                let granted = await notifications.requestAuthorization()
                guard granted else {
                    reminderEnabled = false
                    statusMessage = "Permissão negada. Libere as notificações nos Ajustes do iPhone."
                    return
                }
            }
            let scheduled = await notifications.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
            reminderEnabled = scheduled
            statusMessage = scheduled ? nil : "Não foi possível agendar o lembrete."
        } else {
            notifications.cancelDailyReminder()
            reminderEnabled = false
            statusMessage = nil
        }
    }

    private func updateReminderTime(_ newValue: Date) async {
        let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
        reminderHour = components.hour ?? SettingsDefault.reminderHour
        reminderMinute = components.minute ?? SettingsDefault.reminderMinute
        guard reminderEnabled else { return }
        await notifications.scheduleDailyReminder(hour: reminderHour, minute: reminderMinute)
    }

    private static func date(hour: Int, minute: Int) -> Date {
        Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? Date()
    }

    // MARK: - Dados

    private var dataSection: some View {
        Section {
            LabeledContent("Dias registrados", value: "\(entries.count)")
            LabeledContent("Gratidões escritas", value: "\(entries.reduce(0) { $0 + $1.gratitudeItems.count })")

            Button("Exportar em JSON") { exportData() }
                .disabled(entries.isEmpty)

            Button("Preencher com dados de exemplo") { showsSampleConfirmation = true }

            Button("Apagar todo o histórico", role: .destructive) { showsDeleteConfirmation = true }
                .disabled(entries.isEmpty)
        } header: {
            Text("Seus dados")
        } footer: {
            Text("Tudo fica guardado só neste iPhone. O app não envia nada para lugar nenhum.")
        }
    }

    private func exportData() {
        let snapshots = entries.map(\.snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        do {
            let data = try encoder.encode(snapshots)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("diario-bem-estar.json")
            try data.write(to: url, options: .atomic)
            exportFile = ExportFile(url: url)
        } catch {
            statusMessage = "Não foi possível exportar: \(error.localizedDescription)"
        }
    }

    private func insertSampleData() {
        let calendar = Calendar.current
        let existing = Set(entries.map { calendar.startOfDay(for: $0.day) })
        for snapshot in SampleData.generate(days: 60) where !existing.contains(snapshot.day) {
            context.insert(DailyEntry(snapshot: snapshot))
        }
        try? context.save()
        statusMessage = "Dados de exemplo criados nas datas que estavam vazias."
    }

    private func deleteEverything() {
        for entry in entries {
            context.delete(entry)
        }
        try? context.save()
        statusMessage = "Histórico apagado."
    }

    // MARK: - Sobre

    private var aboutSection: some View {
        Section("Sobre") {
            LabeledContent("Versão", value: Bundle.main.appVersion)
            Text("Correlação não é causa: as estatísticas mostram o que costuma andar junto nos seus dias. O app não substitui acompanhamento profissional.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// Folha de compartilhamento do sistema, para o arquivo exportado.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension Bundle {
    var appVersion: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: DailyEntry.self, inMemory: true)
        .environment(NotificationManager.shared)
}
