import SwiftUI
import SwiftData

@main
struct DSAQuestApp: App {
    /// One shared SwiftData container for the whole app.
    let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                Problem.self,
                ReviewLogEntry.self,
                PatternOnePager.self,
                AppSettingsModel.self,
                MiscState.self
            ])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        // First-launch seeding happens the first time the store is empty.
        SeedInstaller.installIfNeeded(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
