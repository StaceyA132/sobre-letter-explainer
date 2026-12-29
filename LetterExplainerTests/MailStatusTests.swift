// LetterExplainerTests/MailStatusTests.swift

import Foundation
import Testing
@testable import LetterExplainer

struct MailStatusTests {

    private let quote = "Please pay the balance of $808.00 by December 14, 2026."

    private func status(deadline: String?, amount: String? = "$808.00", today: String) -> MailStatus {
        let action = LetterAction(step: "Pay.", deadline: deadline, amount: amount, quote: quote)
        let explanation = LetterExplanation(letterType: .bill, sender: "Test", summary: "A bill.",
                                            actions: [action], phoneNumber: nil)
        return MailStatus(explanation: explanation, pages: [quote], today: MailStatus.date(from: today)!)
    }

    @Test("Shows the amount and date, and is only urgent in the last week")
    func dueDates() {
        let early = status(deadline: "December 14, 2026", today: "December 1, 2026")
        #expect(early == MailStatus(text: "$808.00 due Dec 14", isUrgent: false))

        let soon = status(deadline: "December 14, 2026", today: "December 7, 2026")
        #expect(soon == MailStatus(text: "$808.00 due Dec 14", isUrgent: true))

        let late = status(deadline: "December 14, 2026", today: "January 2, 2027")
        #expect(late == MailStatus(text: "$808.00 was due Dec 14, 2026", isUrgent: true))
    }

    @Test("Never shows a date that isn't in the letter")
    func inventedDate() {
        let invented = status(deadline: "December 24, 2026", today: "December 7, 2026")
        #expect(invented == MailStatus(text: "1 thing to do", isUrgent: false))
    }

    @Test("Leaves out the amount when there isn't one")
    func noAmount() {
        #expect(status(deadline: "December 14, 2026", amount: nil,
                       today: "December 1, 2026").text == "Due Dec 14")
    }

    @Test("Doesn't guess dates that mean different days in different countries")
    func unclearDate() {
        #expect(MailStatus.date(from: "03/04/2026") == nil)
    }

    @Test("Finds the due date in the AI's quote")
    func dateInQuote() {
        #expect(MailStatus.dueDate(inQuote: quote) == "December 14, 2026")
        #expect(MailStatus.dueDate(inQuote: "Your visit was on October 3, 2026.") == nil)
    }

    // The wording of the sample hospital bill.
    private let bill = """
        BALANCE DUE FROM PATIENT:             $808.00

        Please pay the balance of $808.00 by December 14, 2024
        to avoid a late fee of $25.00.
        """

    @Test("Finds the due date next to the amount, in the letter's own words")
    func payByDate() throws {
        let found = try #require(MailStatus.payBy(amount: "$808.00", in: bill))
        #expect(found.deadline == "December 14, 2024")
        #expect(found.quote == "Please pay the balance of $808.00 by December 14, 2024")
        #expect(FactChecker.checkQuote(found.quote, in: bill) == .confirmed)
        #expect(FactChecker.checkValueInQuote(found.deadline, quote: found.quote) == .confirmed)
        #expect(FactChecker.checkValueInQuote("$808.00", quote: found.quote) == .confirmed)
    }

    @Test("Allows a line break between the amount and the date")
    func payByAcrossLines() throws {
        let letter = "Please pay $808.00\nby December\n14, 2024."
        let found = try #require(MailStatus.payBy(amount: "$808.00", in: letter))
        #expect(found.deadline == "December 14, 2024")
        #expect(FactChecker.checkQuote(found.quote, in: letter) == .confirmed)
    }

    @Test("Finds nothing for part of an amount, or one with no date",
          arguments: ["$80", "$808", "$25.00", "$999.00", ""])
    func payByWrongAmount(amount: String) {
        #expect(MailStatus.payBy(amount: amount, in: bill) == nil)
    }

    @Test("Finds nothing without a date, or when the date belongs to another amount", arguments: [
        "Please pay the balance of $808.00 soon.",
        "You paid $808.00. The rest is due December 14, 2024.",
        "You paid $808.00 and still owe $30 by December 14, 2024."
    ])
    func payByNoDate(letter: String) {
        #expect(MailStatus.payBy(amount: "$808.00", in: letter) == nil)
    }

    private func cleaned(_ action: LetterAction, letter: String? = nil) -> LetterAction {
        let explanation = LetterExplanation(letterType: .bill, sender: "Test", summary: "",
                                            actions: [action], phoneNumber: nil)
        return LetterExplainerService.cleaned(explanation, letterText: letter ?? bill).actions[0]
    }

    @Test("Puts back the letter's own currency sign")
    func currencySign() {
        let fixed = cleaned(LetterAction(step: "Avoid the fee.", deadline: nil, amount: "€25.00",
                                         quote: "to avoid a late fee of €25.00."))
        #expect(fixed.quote == "to avoid a late fee of $25.00.")
        #expect(fixed.amount == "$25.00")
    }

    @Test("Leaves the currency alone when the letter doesn't prove the change", arguments: [
        // Two currencies: we can't know which one was meant.
        ("The fee is $25.00 or £20.00.", "€25.00", "The fee is €25.00 or £20.00."),
        // The amount isn't in the letter with any sign, or is only part of one.
        ("The fee is $25.00.", "€30.00", "The fee is €30.00."),
        ("The fee is $250.", "€25", "The fee is €25."),
        // The letter has no currency sign at all.
        ("The fee is 25.00.", "€25.00", "The fee is €25.00.")
    ])
    func currencyUnchanged(letter: String, amount: String, quote: String) {
        let action = LetterAction(step: "Pay.", deadline: nil, amount: amount, quote: quote)
        #expect(cleaned(action, letter: letter) == action)
    }

    @Test("Repairs a step with no deadline or a miscopied quote, but never invents one")
    func repairsSteps() {
        let repaired = LetterAction(step: "Pay $808.00.", deadline: "December 14, 2024", amount: "$808.00",
                                    quote: "Please pay the balance of $808.00 by December 14, 2024")

        // No deadline or amount: the amount comes from the step.
        #expect(cleaned(LetterAction(step: "Pay $808.00.", deadline: "", amount: nil,
                                     quote: "BALANCE DUE FROM PATIENT: $808.00")) == repaired)
        // The AI wrote the wrong currency in the quote.
        #expect(cleaned(LetterAction(step: "Pay $808.00.", deadline: "December 14, 2024", amount: "$808.00",
                                     quote: "Please pay the balance of €808.00 by December 14, 2024")) == repaired)
        // An amount that isn't in the letter changes nothing.
        let invented = LetterAction(step: "Pay $900.00.", deadline: nil, amount: "$900.00", quote: "Pay now.")
        #expect(cleaned(invented) == invented)
    }

    @Test("Turns capital letters into a normal name", arguments: [
        ("VALLEY GENERAL HOSPITAL", "Valley General Hospital"),
        ("DEPARTMENT OF HEALTH", "Department of Health"),
        ("IRS", "IRS"),
        ("BlueCross", "BlueCross")
    ])
    func senderNames(sender: String, expected: String) {
        let explanation = LetterExplanation(letterType: .other, sender: sender, summary: "",
                                            actions: [], phoneNumber: nil)
        #expect(explanation.senderName == expected)
    }
}
