// LetterExplainerTests/DueDateEventTests.swift

import Foundation
import Testing
@testable import LetterExplainer

struct DueDateEventTests {

    private let quote = "Please pay the balance of $808.00 by December 14, 2026."
    private let hour: TimeInterval = 60 * 60

    private func event(deadline: String? = "December 14, 2026",
                       amount: String? = "$808.00",
                       quote: String? = nil,
                       on today: String,
                       hour: Int = 8) -> DueDateEvent? {
        let quote = quote ?? self.quote
        let action = LetterAction(step: "Pay.", deadline: deadline, amount: amount, quote: quote)
        let explanation = LetterExplanation(letterType: .bill, sender: "VALLEY GENERAL HOSPITAL",
                                            summary: "A bill.", actions: [action], phoneNumber: nil)
        let now = Calendar.current.date(byAdding: .hour, value: hour, to: MailStatus.date(from: today)!)!
        return DueDateEvent(explanation: explanation, pages: [quote], now: now)
    }

    @Test("Has the amount, sender, day and both alerts")
    func fullEvent() throws {
        let full = try #require(event(on: "December 1, 2026"))
        #expect(full.title == "$808.00 due: Valley General Hospital")
        #expect(full.day == MailStatus.date(from: "December 14, 2026"))
        #expect(full.alerts == [-63 * hour, 9 * hour])
    }

    @Test("Leaves out an amount that isn't in the letter")
    func amounts() {
        #expect(event(amount: nil, on: "December 1, 2026")?.title == "Due: Valley General Hospital")
        #expect(event(amount: "$999.00", on: "December 1, 2026")?.title == "Due: Valley General Hospital")
    }

    @Test("Skips alerts that have already passed")
    func pastAlerts() {
        #expect(event(on: "December 11, 2026", hour: 8)?.alerts == [-63 * hour, 9 * hour])
        #expect(event(on: "December 11, 2026", hour: 10)?.alerts == [9 * hour])
        #expect(event(on: "December 14, 2026", hour: 10)?.alerts == [])
    }

    @Test("No event for a date that has passed, is missing, unclear or not in the letter")
    func noEvent() {
        #expect(event(on: "December 14, 2026", hour: 23) != nil)
        #expect(event(on: "December 15, 2026") == nil)
        #expect(event(deadline: nil, on: "December 1, 2026") == nil)
        #expect(event(deadline: "December 20, 2026", on: "December 1, 2026") == nil)
        #expect(event(deadline: "12/11/2026", quote: "Pay $808.00 by 12/11/2026.",
                      on: "December 1, 2026") == nil)
    }
}

struct SampleDatesTests {

    @Test("The sample bill is due in 3 weeks, with the same gaps between its dates")
    func hospitalBill() async throws {
        let original = try #require(await SampleLetterPickerView.loadText(filename: "sample_hospital_bill"))
        let today = try #require(MailStatus.date(from: "December 29, 2026"))
        let moved = SampleDates.movedForward(original, today: today)

        #expect(moved.contains("Statement Date:  December 20, 2026"))
        #expect(moved.contains("Due Date:  January 19, 2027"))
        #expect(moved.contains("Date of Service:  November 8, 2026"))
        #expect(moved.contains("Please pay the balance of $808.00 by January 19, 2027"))

        // Only the four dates change.
        #expect(!moved.contains(", 2024"))
        #expect(moved.contains("VGH-2024-087432"))
        let date = /[A-Z][a-z]+ \d{1,2}, \d{4}/
        #expect(moved.replacing(date, with: "") == original.replacing(date, with: ""))
    }
}
