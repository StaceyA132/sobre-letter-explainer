// LetterExplainerApp.swift

import SwiftUI
import SwiftData

@main
struct LetterExplainerApp: App {

    // The welcome shows once. Change the number in this key to show a new
    // version of it one time to people who already have the app.
    @AppStorage("hasSeenWelcome2") private var hasSeenWelcome = false

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([Letter.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            if hasSeenWelcome {
                HomeView()
            } else {
                WelcomeView {
                    hasSeenWelcome = true
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
