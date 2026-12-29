// Models/Letter.swift

import Foundation
import SwiftData

@Model
final class Letter {
    var dateAdded: Date
    var pages: [String]
    var languageCode: String
    var explanationJSON: Data?

    /// Saved translations, one per language, so each is only made once.
    var translationsJSON: Data?

    /// True once the person says they have handled this letter.
    var isDone: Bool = false

    /// True once the person has saved the due date to their calendar.
    var isInCalendar: Bool = false

    var displayTitle: String {
        "Letter – \(dateAdded.formatted(date: .abbreviated, time: .omitted))"
    }

    init(pages: [String], languageCode: String = "und") {
        self.dateAdded    = Date()
        self.pages        = pages
        self.languageCode = languageCode
    }

    func savedTranslation(for language: AppLanguage) -> TranslatedExplanation? {
        allTranslations[language.id]
    }

    func save(_ translation: TranslatedExplanation, for language: AppLanguage) {
        var all = allTranslations
        all[language.id] = translation
        translationsJSON = try? JSONEncoder().encode(all)
    }

    private var allTranslations: [String: TranslatedExplanation] {
        guard let translationsJSON else { return [:] }
        return (try? JSONDecoder().decode([String: TranslatedExplanation].self,
                                          from: translationsJSON)) ?? [:]
    }
}
