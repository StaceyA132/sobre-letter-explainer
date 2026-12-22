
import Testing
import Foundation
import NaturalLanguage
@testable import LetterExplainer

@Suite("LanguageDetector")
struct LanguageDetectorTests {
    @Test("Detects English") func detectsEnglish() async {
        let result = await LanguageDetector.shared.dominantLanguage(
            of: "Dear Mr. Smith, please find enclosed your hospital bill.")
        #expect(result.rawValue == "en")
    }
    @Test("Detects Spanish") func detectsSpanish() async {
        let result = await LanguageDetector.shared.dominantLanguage(
            of: "Estimada señora, le informamos que su cobertura vence el próximo mes.")
        #expect(result.rawValue == "es")
    }
    @Test("Detects French") func detectsFrench() async {
        let result = await LanguageDetector.shared.dominantLanguage(
            of: "Madame, nous avons le plaisir de vous informer de la sortie scolaire.")
        #expect(result.rawValue == "fr")
    }
    @Test("Hypotheses sorted by confidence") func sorted() async {
        let hypotheses = await LanguageDetector.shared.detect(text: "This is clearly English.")
        let confidences = hypotheses.map { $0.confidence }
        #expect(confidences == confidences.sorted(by: >))
    }
}

@Suite("LetterExplanation persistence")
struct LetterExplanationPersistenceTests {
    @Test("Round-trip encode and decode") func roundTrip() throws {
        let original = LetterExplanation(
            letterType: .bill, sender: "Valley General Hospital",
            summary: "You owe $808.00 for a knee procedure.",
            actions: [LetterAction(step: "Pay the balance", deadline: "December 14, 2024",
                                   amount: "$808.00",
                                   quote: "Please pay the balance of $808.00")],
            phoneNumber: LetterPhoneNumber(number: "(800) 555-0142",
                                           quote: "Call us at (800) 555-0142"))
        let decoded = try LetterExplanation.decode(from: try original.encoded())
        #expect(decoded.letterType == original.letterType)
        #expect(decoded.sender == original.sender)
        #expect(decoded.actions.first?.deadline == "December 14, 2024")
        #expect(decoded.phoneNumber?.number == "(800) 555-0142")
    }
    @Test("No phone number") func noPhone() throws {
        let exp = LetterExplanation(letterType: .school, sender: "École",
                                    summary: "Trip notice.", actions: [], phoneNumber: nil)
        let decoded = try LetterExplanation.decode(from: try exp.encoded())
        #expect(decoded.phoneNumber == nil)
    }
}

@Suite("LetterType")
struct LetterTypeTests {
    @Test("Display names") func displayNames() {
        for t in LetterType.allCases { #expect(!t.displayName.isEmpty) }
    }
    @Test("SF Symbols") func symbols() {
        for t in LetterType.allCases { #expect(!t.systemImage.isEmpty) }
    }
}

@Suite("LetterExplainerService")
struct LetterExplainerServiceTests {
    @Test("Availability readable") func availability() async {
        let reason = await LetterExplainerService.shared.unavailabilityReason
        if let reason { #expect(reason.errorDescription?.isEmpty == false) }
    }
}
