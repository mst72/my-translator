import SwiftUI
import SwiftData

@main
struct MyTranslateApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            TranslationRecord.self,
            MorphologyEntry.self,
            GrammarRule.self,
            DiscussionMessage.self,
            VocabularyCard.self,
            ReviewRecord.self,
            Exercise.self,
            UserSettings.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)

        MenuBarExtra("MyTranslate", systemImage: "character.book.closed") {
            MenuBarView()
        }
        .menuBarExtraStyle(.window)
        .modelContainer(sharedModelContainer)
    }
}
