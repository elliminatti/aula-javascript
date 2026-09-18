import SwiftUI
import SwiftData

@main
struct DiarioBemEstarApp: App {

    /// Um único container para todo o app. O histórico é local: nada sai do aparelho.
    private let modelContainer: ModelContainer = {
        let schema = Schema([DailyEntry.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Não foi possível abrir o banco do Diário do Bem-Estar: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
