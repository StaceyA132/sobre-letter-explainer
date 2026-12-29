// Services/ScreenLabels.swift
// The fixed words on the letter screen, such as "What to do", in the person's
// language. Each language is translated once and then remembered.

import Foundation

enum ScreenLabel: String, CaseIterable {
    case doThisBy     = "Do this by"
    case whatItSays   = "What it says"
    case whatToDo     = "What to do"
    case confirmed    = "Confirmed"
    case seeInLetter  = "See it in the letter"
    case notConfirmed = "I couldn't confirm this. Please look at the letter."
    case notFound     = "I couldn't find these numbers in the letter:"
    case addToCalendar   = "Add to calendar"
    case addedToCalendar = "Added to your calendar"
    case addAgain        = "Add it again"
    case disclaimer   = "Sobre can make mistakes. It is not legal, medical or financial advice."
}

struct ScreenLabels {

    private let translated: [String: String]

    /// With no translations, every label is in English.
    init(translated: [String: String] = [:]) {
        self.translated = translated
    }

    /// The label in the person's language, or in English if there isn't one yet.
    subscript(_ label: ScreenLabel) -> String {
        translated[label.rawValue] ?? label.rawValue
    }

    /// Labels saved earlier, or nil if this language is new.
    static func saved(for language: AppLanguage) -> ScreenLabels? {
        if language.isEnglish { return ScreenLabels() }
        guard let saved = UserDefaults.standard.dictionary(forKey: key(language)) as? [String: String],
              ScreenLabel.allCases.allSatisfy({ saved[$0.rawValue] != nil }) else { return nil }
        return ScreenLabels(translated: saved)
    }

    @MainActor
    static func translate(to language: AppLanguage, using translator: Translator) async throws -> ScreenLabels {
        let english = ScreenLabel.allCases.map(\.rawValue)
        let result = try await translator.translate(english, from: .english, to: language)
        let pairs = Dictionary(uniqueKeysWithValues: zip(english, result))
        UserDefaults.standard.set(pairs, forKey: key(language))
        return ScreenLabels(translated: pairs)
    }

    private static func key(_ language: AppLanguage) -> String { "screenLabels." + language.id }
}
