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
