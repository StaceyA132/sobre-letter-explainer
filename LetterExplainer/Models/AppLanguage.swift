// Models/AppLanguage.swift
// A language the person can read their explanations in.

import Foundation

struct AppLanguage: Identifiable, Hashable {

    /// A short code: "es", "ar", "zh-Hans".
    let id: String

    static let english = AppLanguage(id: "en")

    /// The language the phone is set to.
    static var phoneLanguage: AppLanguage {
        guard let code = Locale.preferredLanguages.first else { return .english }
        return AppLanguage(Locale.Language(identifier: code)) ?? .english
    }

    init(id: String) {
        self.id = id
    }

    /// Drops the country, so "es-MX" and "es-ES" are both Spanish. Chinese keeps
    /// its script, because Simplified and Traditional are written differently.
    init?(_ language: Locale.Language) {
        guard let code = language.languageCode?.identifier, code != "und" else { return nil }
        if code == "zh" {
            let full = Locale.Language(identifier: language.maximalIdentifier)
            id = "zh-" + (full.script?.identifier ?? "Hans")
        } else {
            id = code
        }
    }

    /// The five languages offered on the welcome screen, out of the ones this
    /// phone can use. The saved language comes first if it isn't a usual one.
    static func quickChoices(saved: AppLanguage, available: [AppLanguage]) -> [AppLanguage] {
        let usual = ["en", "es", "fr", "pt", "zh-Hans"].map { AppLanguage(id: $0) }
        let wanted = (usual.contains(saved) ? usual : [saved] + usual).filter(available.contains)
        let others = available.filter { !wanted.contains($0) }
        return Array((wanted + others).prefix(5))
    }

    var isEnglish: Bool { id == "en" }

    var localeLanguage: Locale.Language { Locale.Language(identifier: id) }

    /// The name in the language itself, such as "Español" or "العربية".
    var ownName: String {
        let locale = Locale(identifier: id)
        let name = locale.localizedString(forIdentifier: id) ?? id
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }

    /// The name in English, used in the instructions for the AI and in search.
    var englishName: String {
        Locale(identifier: "en").localizedString(forIdentifier: id) ?? id
    }

    var isRightToLeft: Bool {
        localeLanguage.characterDirection == .rightToLeft
    }
}

/// The parts of an explanation that get translated. Dates, amounts, phone
/// numbers and quotes are not here, because they always come from the letter.
struct TranslatedExplanation: Codable, Equatable {
    var summary: String
    /// One per action, in the same order as LetterExplanation.actions.
    var steps: [String]
    /// True if some part stayed in English because a number changed.
    var isPartlyEnglish: Bool
}
