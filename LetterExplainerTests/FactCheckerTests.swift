// LetterExplainerTests/FactCheckerTests.swift
// Swift Testing tests for FactChecker.swift.
// No AI, no network — pure logic tests that run instantly in the Simulator.

import Testing
@testable import LetterExplainer

// ─────────────────────────────────────────────
// MARK: – Shared test data
// ─────────────────────────────────────────────

// A realistic letter snippet used across several tests.
private let hospitalLetter = """
    Valley General Hospital
    Please pay the balance of $808.00 by December 14, 2024 to avoid a late fee of $25.00.
    You may call us at (800) 555-0142 Monday through Friday.
    """

// ─────────────────────────────────────────────
// MARK: – Quote checking
// ─────────────────────────────────────────────

@Suite("FactChecker – quote checking")
struct QuoteCheckTests {

    @Test("A quote that appears in the letter is confirmed")
    func correctQuoteIsConfirmed() {
        let quote  = "Please pay the balance of $808.00 by December 14, 2024"
        let status = FactChecker.checkQuote(quote, in: hospitalLetter)
        #expect(status == .confirmed)
    }

    @Test("A quote that does not appear in the letter is unconfirmed")
    func inventedQuoteIsUnconfirmed() {
        let quote  = "Please pay $999.00 by January 1, 2025"
        let status = FactChecker.checkQuote(quote, in: hospitalLetter)
        #expect(status == .unconfirmed)
    }

    @Test("An empty quote is never confirmed")
    func emptyQuoteIsUnconfirmed() {
        let status = FactChecker.checkQuote("", in: hospitalLetter)
        #expect(status == .unconfirmed)
    }

    @Test("A whitespace-only quote is never confirmed")
    func whitespaceQuoteIsUnconfirmed() {
        let status = FactChecker.checkQuote("   \n\t  ", in: hospitalLetter)
        #expect(status == .unconfirmed)
    }

    @Test("Quote matching ignores case differences")
    func quoteMatchingIgnoresCase() {
        // The letter has "Please pay" but we check with "please pay".
        let quote  = "please pay the balance of $808.00 by december 14, 2024"
        let status = FactChecker.checkQuote(quote, in: hospitalLetter)
        #expect(status == .confirmed)
    }

    @Test("Quote matching ignores extra whitespace and line breaks")
    func quoteMatchingIgnoresWhitespace() {
        // Insert extra spaces and a newline into the quote.
        let quote  = "Please  pay  the balance\nof $808.00 by December 14, 2024"
        let status = FactChecker.checkQuote(quote, in: hospitalLetter)
        #expect(status == .confirmed)
    }
}

// ─────────────────────────────────────────────
// MARK: – Value-in-quote checking
// ─────────────────────────────────────────────

@Suite("FactChecker – value in quote")
struct ValueInQuoteTests {

    @Test("A correct amount is confirmed inside its quote")
    func correctAmountIsConfirmed() {
        let quote  = "Please pay the balance of $808.00 by December 14, 2024"
        let status = FactChecker.checkValueInQuote("$808.00", quote: quote)
        #expect(status == .confirmed)
    }

    @Test("An invented date is not confirmed inside the quote")
    func inventedDateIsUnconfirmed() {
        // The quote has December 14, 2024 but we check for January 1, 2025.
        let quote  = "Please pay the balance of $808.00 by December 14, 2024"
        let status = FactChecker.checkValueInQuote("January 1, 2025", quote: quote)
        #expect(status == .unconfirmed)
    }

    @Test("A changed amount is not confirmed inside the quote")
    func changedAmountIsUnconfirmed() {
        // Quote has $808.00 but we check for $800.00.
        let quote  = "Please pay the balance of $808.00 by December 14, 2024"
        let status = FactChecker.checkValueInQuote("$800.00", quote: quote)
        #expect(status == .unconfirmed)
    }

    @Test("$85 does not match $850 (whole-value boundary check)")
    func partialAmountDoesNotMatch() {
        // The letter mentions $850 but NOT $85 on its own.
        let letterWithEightyFifty = "Your balance is $850.00 due today."
        let quote  = "Your balance is $850.00 due today."
        // $850.00 is in the quote — confirmed.
        let correctStatus = FactChecker.checkValueInQuote("$850.00", quote: quote)
        #expect(correctStatus == .confirmed)
        // $85 alone must NOT be confirmed because $850 is a larger number.
        let partialStatus = FactChecker.checkValueInQuote("$85", quote: letterWithEightyFifty)
        #expect(partialStatus == .unconfirmed)
    }

    @Test("85 does not match 850 (plain number boundary check)")
    func plainPartialNumberDoesNotMatch() {
        let quote = "Reference number 850 applies to your account."
        let status = FactChecker.checkValueInQuote("85", quote: quote)
        #expect(status == .unconfirmed)
    }
}

// ─────────────────────────────────────────────
// MARK: – Punctuation around values
// ─────────────────────────────────────────────

@Suite("FactChecker – punctuation")
struct PunctuationTests {

    @Test("A date at the end of a sentence is confirmed")
    func dateBeforeFullStop() {
        let status = FactChecker.checkValueInQuote("December 14, 2024",
                                                   quote: "Payment is due by December 14, 2024.")
        #expect(status == .confirmed)
    }

    @Test("$850 does not match $850.99, and 234 does not match 1,234")
    func partsOfLongerNumbers() {
        #expect(FactChecker.checkValueInQuote("$850", quote: "Pay $850.99 now") == .unconfirmed)
        #expect(FactChecker.checkValueInQuote("234", quote: "Pay 1,234 now") == .unconfirmed)
    }

    @Test("A real date, percentage, time or rounded amount is not flagged")
    func realNumbersAreNotFlagged() {
        let letter = "Pay $808.00 by December 14, 2024. Co-insurance (20%). Leave at 8h45."
        let summary = "Pay $808 by December 14, 2024. Your share is 20%. Leave at 8:45."
        #expect(FactChecker.flaggedNumbers(in: summary, letterText: letter).isEmpty)
    }

    @Test("A changed day is flagged")
    func changedDayIsFlagged() {
        #expect(FactChecker.flaggedNumbers(in: "Pay by December 15, 2024.",
                                           letterText: hospitalLetter) == ["15"])
    }
}

// ─────────────────────────────────────────────
// MARK: – Full explanation check
// ─────────────────────────────────────────────

@Suite("FactChecker – full explanation")
struct FullCheckTests {

    @Test("A correct action with real quote, deadline, and amount is fully confirmed")
    func correctActionFullyConfirmed() {
        let action = LetterAction(
            step:     "Pay the balance",
            deadline: "December 14, 2024",
            amount:   "$808.00",
            quote:    "Please pay the balance of $808.00 by December 14, 2024"
        )
        let explanation = LetterExplanation(
            letterType:  .bill,
            sender:      "Valley General Hospital",
            summary:     "You owe $808.00.",
            actions:     [action],
            phoneNumber: nil
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        let checked = result.actions[0]
        #expect(checked.quoteStatus    == .confirmed)
        #expect(checked.deadlineStatus == .confirmed)
        #expect(checked.amountStatus   == .confirmed)
        #expect(checked.flaggedNumbers.isEmpty)
    }

    @Test("An action whose quote is not in the letter is unconfirmed")
    func quoteNotInLetterIsUnconfirmed() {
        let action = LetterAction(
            step:     "Pay immediately",
            deadline: nil,
            amount:   nil,
            quote:    "This sentence is not in the letter at all."
        )
        let explanation = LetterExplanation(
            letterType: .bill, sender: "Test",
            summary: "Pay now.", actions: [action], phoneNumber: nil
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        #expect(result.actions[0].quoteStatus == .unconfirmed)
    }

    @Test("Letter with no deadline produces nil deadlineStatus")
    func noDeadlineProducesNilStatus() {
        let action = LetterAction(
            step:     "Call the office",
            deadline: nil,
            amount:   nil,
            quote:    "You may call us at (800) 555-0142 Monday through Friday."
        )
        let explanation = LetterExplanation(
            letterType: .medical, sender: "Test",
            summary: "Call us.", actions: [action], phoneNumber: nil
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        #expect(result.actions[0].deadlineStatus == nil)
        #expect(result.actions[0].amountStatus   == nil)
    }

    @Test("A phone number found in its quote is confirmed")
    func phoneConfirmed() {
        let phone = LetterPhoneNumber(
            number: "(800) 555-0142",
            quote:  "You may call us at (800) 555-0142 Monday through Friday."
        )
        let explanation = LetterExplanation(
            letterType: .bill, sender: "Valley General Hospital",
            summary: "Call (800) 555-0142.", actions: [], phoneNumber: phone
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        #expect(result.phone?.quoteStatus  == .confirmed)
        #expect(result.phone?.numberStatus == .confirmed)
    }

    private func checkPhone(_ number: String) -> CheckedPhone? {
        let explanation = LetterExplanation(
            letterType: .bill, sender: "Test", summary: "Call.", actions: [],
            phoneNumber: LetterPhoneNumber(number: number, quote: "Call billing.")
        )
        return FactChecker.check(explanation: explanation, pages: [hospitalLetter]).phone
    }

    @Test("A real phone number is confirmed even if the AI's quote is wrong")
    func phoneWithWrongQuote() {
        let phone = checkPhone("800-555-0142")
        #expect(phone?.numberStatus == .confirmed)
        #expect(phone?.evidence == "You may call us at (800) 555-0142 Monday through Friday.")
    }

    @Test("A phone number that is not in the letter is unconfirmed")
    func inventedPhone() {
        #expect(checkPhone("(800) 555-0143")?.numberStatus == .unconfirmed)
    }

    @Test("A number in the summary that is not in the letter is flagged")
    func inventedNumberInSummaryIsFlagged() {
        let explanation = LetterExplanation(
            letterType: .bill, sender: "Valley General",
            // $999.00 does not appear in hospitalLetter
            summary:    "You owe $999.00 to the hospital.",
            actions:    [],
            phoneNumber: nil
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        #expect(result.flaggedSummaryNumbers.contains("$999.00"))
    }

    @Test("A number in the summary that IS in the letter is not flagged")
    func correctNumberInSummaryIsNotFlagged() {
        let explanation = LetterExplanation(
            letterType: .bill, sender: "Valley General",
            // $808.00 appears in hospitalLetter
            summary:    "You owe $808.00 to the hospital.",
            actions:    [],
            phoneNumber: nil
        )
        let result = FactChecker.check(explanation: explanation, pages: [hospitalLetter])
        #expect(!result.flaggedSummaryNumbers.contains("$808.00"))
    }
}

// ─────────────────────────────────────────────
// MARK: – Normalisation helper
// ─────────────────────────────────────────────

@Suite("FactChecker – normalise helper")
struct NormaliseTests {

    @Test("Normalise collapses whitespace and lowercases")
    func normaliseCollapses() {
        let input    = "Dear  Mr.\nSmith,\t please\nrespond."
        let expected = "dear mr. smith, please respond."
        #expect(FactChecker.normalise(input) == expected)
    }

    @Test("Normalise of empty string is empty")
    func normaliseEmpty() {
        #expect(FactChecker.normalise("").isEmpty)
    }
}
