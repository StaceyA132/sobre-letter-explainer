// Services/LanguageDetector.swift
//
// Detects the language of text using Apple's Natural Language framework.
//
// NLLanguageRecognizer runs entirely on-device. It looks at letter patterns
// and word frequencies to guess the language, returning a ranked list of
// BCP-47 codes (e.g. "es", "fr", "en") with confidence scores.
//
// We also filter the list to languages that Vision's OCR supports, so the
// user never picks a language the scanner can't handle.

import Foundation
import NaturalLanguage
import Vision

// MARK: – LanguageHypothesis

struct LanguageHypothesis: Identifiable, Equatable {
    var id: String { code.rawValue }
    let code: NLLanguage
    let confidence: Double

    var displayName: String {
        Locale.current.localizedString(forLanguageCode: code.rawValue) ?? code.rawValue
    }
}

// MARK: – LanguageDetector

actor LanguageDetector {

    static let shared = LanguageDetector()
    private init() {}

    // Returns up to maxHypotheses candidates, most likely first.
    func detect(text: String, maxHypotheses: Int = 5) -> [LanguageHypothesis] {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(500)))
        return recognizer.languageHypotheses(withMaximum: maxHypotheses)
            .map { LanguageHypothesis(code: $0.key, confidence: $0.value) }
            .sorted { $0.confidence > $1.confidence }
    }

    // Returns hypotheses filtered to languages Vision's OCR can read.
    // Falls back to all hypotheses if the Vision list can't be fetched.
    func supportedHypotheses(from text: String) async -> [LanguageHypothesis] {
        let supported = Self.visionSupportedLanguageCodes()
        guard !supported.isEmpty else { return detect(text: text) }
        return detect(text: text).filter { h in
            let c = h.code.rawValue
            return supported.contains(c) ||
                   supported.contains(where: { $0.hasPrefix(c) || c.hasPrefix($0) })
        }
    }

    func dominantLanguage(of text: String) -> NLLanguage {
        detect(text: text).first?.code ?? .undetermined
    }

    // RecognizeTextRequest.supportedRecognitionLanguages() is an instance
    // method in the new Vision async API (iOS 18+). We call it synchronously
    // here by using a fresh request; it doesn't need an image to answer.
    private static func visionSupportedLanguageCodes() -> Set<String> {
        let request = RecognizeTextRequest()
        guard let languages = try? request.supportedRecognitionLanguages() else { return [] }
        // Locale.Language.minimalIdentifier gives us "en", "es", "fr", etc.
        return Set(languages.compactMap { $0.minimalIdentifier })
    }
}
