// LetterExplainerApp.swift

import SwiftUI
import SwiftData

@main
struct LetterExplainerApp: App {

    // The welcome plays every time the app starts. Only the first time does it
    // stop to show the language choice and the Continue button.
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @State private var showWelcome = true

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
            if showWelcome {
                WelcomeView(isFirstTime: !hasSeenWelcome) {
                    hasSeenWelcome = true
                    withAnimation(.easeInOut(duration: 0.4)) { showWelcome = false }
                }
            } else {
                HomeView()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
