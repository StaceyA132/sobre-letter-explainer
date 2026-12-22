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

        // We feed the first ~500 characters – enough for a confident guess
        // while keeping memory and time low.
        let sample = String(text.prefix(500))
        recognizer.processString(sample)

        // dominantLanguage gives us one answer; hypotheses gives us ranked list.
        let hypotheses = recognizer.languageHypotheses(withMaximum: maxHypotheses)

        // Convert to our value type and sort by confidence descending.
        return hypotheses
            .map { LanguageHypothesis(code: $0.key, confidence: $0.value) }
            .sorted { $0.confidence > $1.confidence }
    }

    /// Return only the languages that Vision's text recogniser supports,
    /// filtered from the full set of hypotheses.
    ///
    /// Why filter?  Vision can only recognise text in languages it was trained
    /// on.  If we show "Swahili" in the picker but Vision can't read it, the
    /// explanation step will fail.  Filtering keeps choices realistic.
    func supportedHypotheses(from text: String) async -> [LanguageHypothesis] {
        // Ask Vision which language codes it can recognise.
        let supported: Set<String>
        do {
            // RecognizeDocumentsRequest exposes supportedRecognitionLanguages.
            let request = RecognizeDocumentsRequest()
            let visionLanguages = try await request.supportedRecognitionLanguages()
            supported = Set(visionLanguages.map { $0 })
        } catch {
            // If we can't get the list, return all hypotheses unfiltered.
            return detect(text: text)
        }

        return detect(text: text).filter { hypothesis in
            // NLLanguage codes are BCP-47 (e.g. "en", "es-419").
            // Vision codes may include region tags – check prefix match too.
            let code = hypothesis.code.rawValue
            return supported.contains(code) ||
                   supported.contains(where: { $0.hasPrefix(code) })
        }
    }

    /// Convenience: return just the best guess as an NLLanguage.
    func dominantLanguage(of text: String) -> NLLanguage {
        detect(text: text).first?.code ?? .undetermined
    }
}
