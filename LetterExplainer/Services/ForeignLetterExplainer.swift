// Services/ForeignLetterExplainer.swift
// Explains a letter written in a language the AI model can't read.
//
// 1. Translate the letter to English, one paragraph at a time.
// 2. Let the AI explain the English version.
// 3. Swap each English quote for the original paragraph it came from, so the
//    fact checker still compares everything with the real letter.

import Foundation

struct LetterParagraph: Equatable {
    var original: String
    var english: String
}

@MainActor
struct ForeignLetterExplainer {

    let translator: Translator

    /// Explains any letter, translating it first only when that is needed.
    func explain(pages: [String], languageCode: String) async throws -> LetterExplanation {
        let language = AppLanguage(Locale.Language(identifier: languageCode))
        let modelLanguages = Translator.modelLanguages

        // Unknown language, or one the model reads: explain it directly.
        guard let language, !modelLanguages.isEmpty, !modelLanguages.contains(language) else {
            return try await LetterExplainerService.shared
                .explain(pages: pages, languageCode: languageCode)
        }

        // Check the AI is ready before translating a whole letter for nothing.
        if let reason = await LetterExplainerService.shared.unavailabilityReason { throw reason }

        let originals = pages.map(Self.paragraphs)
        let english = try await translator.translate(originals.flatMap { $0 },
                                                     from: language, to: .english)
        let pairs = zip(originals.flatMap { $0 }, english)
            .map { LetterParagraph(original: $0, english: $1) }

        // Put the English paragraphs back into pages.
        var position = 0
        let englishPages = originals.map { page -> String in
            let slice = english.dropFirst(position).prefix(page.count)
            position += page.count
            return slice.joined(separator: "\n\n")
        }

        let explanation = try await LetterExplainerService.shared
            .explain(pages: englishPages, languageCode: "en")
        return Self.restoreQuotes(in: explanation, paragraphs: pairs)
    }

    /// Splits a page at blank lines.
    nonisolated static func paragraphs(of page: String) -> [String] {
        var result: [String] = []
        var current: [String] = []
        for line in page.components(separatedBy: .newlines) {
            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                if !current.isEmpty { result.append(current.joined(separator: "\n")) }
                current = []
            } else {
                current.append(line)
            }
        }
        if !current.isEmpty { result.append(current.joined(separator: "\n")) }
        return result
    }

    /// Replaces each English quote with the original paragraph it came from.
    /// A quote we can't place stays as it is, so the fact checker rejects it.
    nonisolated static func restoreQuotes(in explanation: LetterExplanation,
                                          paragraphs: [LetterParagraph]) -> LetterExplanation {
        func original(for quote: String) -> String {
            let wanted = FactChecker.normalise(quote)
            guard !wanted.isEmpty else { return quote }
            return paragraphs.first {
                FactChecker.normalise($0.english).contains(wanted)
            }?.original ?? quote
        }
        var result = explanation
        result.actions = explanation.actions.map { action in
            var action = action
            action.quote = original(for: action.quote)
            return action
        }
        if var phone = explanation.phoneNumber {
            phone.quote = original(for: phone.quote)
            result.phoneNumber = phone
        }
        return result
    }
}
