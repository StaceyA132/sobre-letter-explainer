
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
    @Test("Detects all three sample letters", arguments: [
        ("sample_hospital_bill", "en"),
        ("sample_benefits_renewal_es", "es"),
        ("sample_school_notice_fr", "fr")
    ])
    func detectsSamples(filename: String, expected: String) async throws {
        let text = try #require(await SampleLetterPickerView.loadText(filename: filename))
        let result = await LanguageDetector.shared.dominantLanguage(of: text)
        #expect(result.rawValue == expected)
    }
    @Test("Detects languages that don't put spaces between words", arguments: [
        ("请在十二月十四日之前支付账单。", "zh-Hans"),
        ("十二月十四日までにお支払いください。", "ja"),
        // One English line must not outvote a Chinese letter.
        ("""
        尊敬的客户，您的账单已经准备好了。
        请在十二月十四日之前支付全部余额。
        如果您有任何问题，请致电我们的办公室。
        如果您无法一次付清，可以申请分期付款计划。
        逾期付款将收取额外的费用，请您按时付款。
        感谢您选择我们的医院，祝您身体健康。
        Please call our billing office if you have any questions about this.
        """, "zh-Hans")
    ])
    func detectsUnspaced(text: String, expected: String) async {
        let result = await LanguageDetector.shared.dominantLanguage(of: text)
        #expect(result.rawValue == expected)
    }
    @Test("Judges sentences, not names and addresses") func sampleSkipsAddresses() {
        let sentence = "Please pay the full balance before the end of this month."
        let letter = "VALLEY GENERAL HOSPITAL\n1200 Meadow Drive, Springfield, IL 62701\n" + sentence
        #expect(LanguageDetector.sample(from: letter) == sentence)
        #expect(LanguageDetector.sample(from: "Jordan Rivera") == "Jordan Rivera")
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
