// Services/LanguageDetector.swift
// Detects the language of text using Apple's Natural Language framework.
//
// ── How NLLanguageRecognizer works ───────────────────────────────────────
// NLLanguageRecognizer is part of Apple's Natural Language framework.
// It runs entirely on-device using a small statistical model that looks at
// letter patterns, words, and character frequencies to guess the language.
// It returns a BCP-47 language code like "es" (Spanish) or "fr" (French).
//
// We ask it for the top hypotheses (guesses), not just the top one, so the
// user can pick from a short list rather than accept a potentially wrong guess.
// ─────────────────────────────────────────────────────────────────────────

import Foundation
import NaturalLanguage
import Vision

/// A detected language and the confidence score (0.0 – 1.0).
struct LanguageHypothesis: Identifiable, Equatable {
    var id: String { code.rawValue }

    /// A BCP-47 language code, e.g. "es", "fr", "en".
    let code: NLLanguage

    /// How confident the detector is (0 = wild guess, 1 = certain).
    let confidence: Double

    /// A human-readable display name in the current locale.
    var displayName: String {
        Locale.current.localizedString(forLanguageCode: code.rawValue) ?? code.rawValue
    }
}

actor LanguageDetector {

    static let shared = LanguageDetector()
    private init() {}

    // ─────────────────────────────────────────────────────────────
    // MARK: – Public API
    // ─────────────────────────────────────────────────────────────

    /// Detect the language of a string of text.
    /// - Parameter text: The recognised letter text.
    /// - Parameter maxHypotheses: How many candidate languages to return.
    /// - Returns: Sorted array (most likely first) of language hypotheses.
    func detect(text: String, maxHypotheses: Int = 5) -> [LanguageHypothesis] {
        let recognizer = NLLanguageRecognizer()

        // Names, addresses and codes can look like any language, so we feed the
        // letter's sentences. 2,000 characters is plenty for a confident guess.
        recognizer.processString(Self.sample(from: text))

        // dominantLanguage gives us one answer; hypotheses gives us ranked list.
        let hypotheses = recognizer.languageHypotheses(withMaximum: maxHypotheses)

        // Convert to our value type and sort by confidence descending.
        return hypotheses
            .map { LanguageHypothesis(code: $0.key, confidence: $0.value) }
            .sorted { $0.confidence > $1.confidence }
    }

    private static let maxSampleLength = 2_000

    /// The part of a letter to judge the language by.
    ///
    /// Keeps lines that read like sentences: at least 5 words made only of
    /// letters. If that leaves almost nothing, uses the start of the full text.
    ///
    /// Chinese, Japanese and Thai don't put spaces between words, so we can't
    /// count their words. A line with 5 of those characters in a row is kept.
    static func sample(from text: String) -> String {
        let word = /[\p{L}\p{M}]+(?:['’\-][\p{L}\p{M}]+)*[.,;:!?…]*/
        let noSpaces = /[\p{Han}\p{Hiragana}\p{Katakana}\p{Thai}]{5}/

        let sentences = text.components(separatedBy: .newlines).filter { line in
            let words = line.split(whereSeparator: \.isWhitespace)
            return words.count(where: { $0.wholeMatch(of: word) != nil }) >= 5
                || line.contains(noSpaces)
        }
        .joined(separator: "\n")

        let hasEnough = sentences.count(where: \.isLetter) >= 40
        return String((hasEnough ? sentences : text).prefix(maxSampleLength))
    }

    /// Return only the languages that Vision's text recogniser supports,
    /// filtered from the full set of hypotheses.
    ///
    /// Why filter?  Vision can only recognise text in languages it was trained
    /// on.  If we show "Swahili" in the picker but Vision can't read it, the
    /// explanation step will fail.  Filtering keeps choices realistic.
    func supportedHypotheses(from text: String) async -> [LanguageHypothesis] {
        let supported = Self.visionSupportedLanguageCodes()
        guard !supported.isEmpty else { return detect(text: text) }
        return detect(text: text).filter { h in
            let c = h.code.rawValue
            return supported.contains(c) ||
                   supported.contains(where: { $0.hasPrefix(c) || c.hasPrefix($0) })
        }
    }

    private static func visionSupportedLanguageCodes() -> Set<String> {
        let request = RecognizeTextRequest()
        let languages = request.supportedRecognitionLanguages   // property, no ()
        return Set(languages.compactMap { $0.minimalIdentifier })
    }

    /// Convenience: return just the best guess as an NLLanguage.
    func dominantLanguage(of text: String) -> NLLanguage {
        detect(text: text).first?.code ?? .undetermined
    }
}
