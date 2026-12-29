// LetterExplainerApp.swift

import SwiftUI
import UIKit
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

    init() {
        // Use the serif font for the large title at the top of each screen.
        let style = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .largeTitle)
        if let serif = style.withDesign(.serif)?.withSymbolicTraits(.traitBold) {
            UINavigationBar.appearance().largeTitleTextAttributes = [
                .font: UIFont(descriptor: serif, size: 0)
            ]
        }
    }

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
