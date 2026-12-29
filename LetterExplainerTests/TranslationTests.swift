// LetterExplainerTests/TranslationTests.swift
// Tests for the parts of translating that don't need AI or an iPhone.

import Testing
import Foundation
@testable import LetterExplainer

@Suite("NumberGuard")
struct NumberGuardTests {

    @Test("A good translation keeps its numbers", arguments: [
        ("Pay $808.00 by December 14, 2024.", "Pague $808.00 antes del 14 de diciembre de 2024."),
        ("Pay $1,250.00 now.", "Payez 1 250,00 $ maintenant."),
        ("Pay by December 14, 2024.", "请在2024年12月14日之前付款。"),
        ("Pay by December 14, 2024.", "ادفع قبل ١٤ ديسمبر ٢٠٢٤."),
        ("The office opens at 8:00.", "La oficina abre a las 8.")
    ])
    func goodTranslation(original: String, translation: String) {
        #expect(NumberGuard.numbersMatch(original: original, translation: translation))
    }

    @Test("A changed, missing or invented number is caught", arguments: [
        ("Pay by December 14, 2024.", "Pague antes del 15 de diciembre de 2024."),
        ("Pay $808.00 now.", "Pague ahora."),
        ("Pay the balance.", "Pague el saldo de $500.")
    ])
    func badTranslation(original: String, translation: String) {
        #expect(!NumberGuard.numbersMatch(original: original, translation: translation))
    }
}

@Suite("Translated explanations")
struct AssembleTests {

    @Test("A step with a wrong number stays in English")
    func wrongNumberStaysInEnglish() {
        let result = Translator.assemble(
            originals: ["You owe $808.00.", "Pay by December 14."],
            translated: ["Usted debe $808.00.", "Pague antes del 24 de diciembre."])
        #expect(result.summary == "Usted debe $808.00.")
        #expect(result.steps == ["Pay by December 14."])
        #expect(result.isPartlyEnglish)
    }

    @Test("A missing translation stays in English")
    func missingStaysInEnglish() {
        let result = Translator.assemble(originals: ["Hello.", "Sign the form."],
                                         translated: ["Hola."])
        #expect(result.steps == ["Sign the form."])
        #expect(result.isPartlyEnglish)
    }

    @Test("Each language is saved separately")
    func savedPerLanguage() {
        let letter = Letter(pages: ["Test"])
        let spanish = TranslatedExplanation(summary: "Hola", steps: [], isPartlyEnglish: false)
        letter.save(spanish, for: AppLanguage(id: "es"))
        #expect(letter.savedTranslation(for: AppLanguage(id: "es")) == spanish)
        #expect(letter.savedTranslation(for: AppLanguage(id: "fr")) == nil)
    }
}

@Suite("AppLanguage")
struct AppLanguageTests {

    @Test("Countries are dropped, but Chinese scripts are kept", arguments: [
        ("es-MX", "es"), ("en-US", "en"), ("zh-TW", "zh-Hant"), ("zh-CN", "zh-Hans")
    ])
    func shortCodes(identifier: String, expected: String) {
        #expect(AppLanguage(Locale.Language(identifier: identifier))?.id == expected)
    }

    @Test("The welcome offers five languages, with the saved one always included", arguments: [
        // A usual language keeps the usual order.
        ("es", ["de", "en", "es", "fr", "it", "pt", "zh-Hans"], ["en", "es", "fr", "pt", "zh-Hans"]),
        // Another language goes first.
        ("de", ["de", "en", "es", "fr", "it", "pt", "zh-Hans"], ["de", "en", "es", "fr", "pt"]),
        // Languages this phone doesn't have are left out, and others fill the gaps.
        ("nl", ["de", "en", "es", "it", "ja", "ko"], ["en", "es", "de", "it", "ja"]),
        ("en", ["en"], ["en"])
    ])
    func quickChoices(saved: String, available: [String], expected: [String]) {
        let choices = AppLanguage.quickChoices(saved: AppLanguage(id: saved),
                                               available: available.map { AppLanguage(id: $0) })
        #expect(choices.map(\.id) == expected)
    }

    @Test("Arabic reads from right to left and Spanish does not")
    func direction() {
        #expect(AppLanguage(id: "ar").isRightToLeft)
        #expect(!AppLanguage(id: "es").isRightToLeft)
    }
}

@Suite("Letters translated before explaining")
struct ForeignLetterTests {

    private let paragraphs = [
        LetterParagraph(original: "ادفع 85 دولارًا الآن.", english: "Pay 85 dollars now."),
        LetterParagraph(original: "شكرًا لك.", english: "Thank you.")
    ]

    private func explanation(quote: String) -> LetterExplanation {
        LetterExplanation(letterType: .bill, sender: "Test", summary: "Pay 85 dollars.",
                          actions: [LetterAction(step: "Pay", deadline: nil, amount: "85", quote: quote)],
                          phoneNumber: nil)
    }

    @Test("An English quote is swapped for the original paragraph and passes the check")
    func quoteIsRestored() {
        let result = ForeignLetterExplainer.restoreQuotes(
            in: explanation(quote: "pay 85 dollars"), paragraphs: paragraphs)
        #expect(result.actions[0].quote == paragraphs[0].original)

        let checked = FactChecker.check(explanation: result, pages: paragraphs.map(\.original))
        #expect(checked.actions[0].amountStatus == .confirmed)
    }

    @Test("An invented quote is still rejected")
    func inventedQuote() {
        let result = ForeignLetterExplainer.restoreQuotes(
            in: explanation(quote: "Pay 99 dollars today"), paragraphs: paragraphs)
        let checked = FactChecker.check(explanation: result, pages: paragraphs.map(\.original))
        #expect(checked.actions[0].quoteStatus == .unconfirmed)
        #expect(checked.actions[0].amountStatus == .unconfirmed)
    }

    @Test("A page is split at blank lines")
    func splitting() {
        #expect(ForeignLetterExplainer.paragraphs(of: "One\ntwo\n\n\nThree\n") == ["One\ntwo", "Three"])
    }
}
