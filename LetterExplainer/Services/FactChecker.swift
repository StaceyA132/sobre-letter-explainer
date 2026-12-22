// Services/FactChecker.swift
// Pure Swift — no AI, no network, no frameworks beyond Foundation.
//
// What this file does in plain words
// ───────────────────────────────────
// The AI produces quotes, deadlines, amounts, and phone numbers.
// The fact checker reads the original letter pages and asks three questions
// for every piece of information:
//
//   1. Does the quote actually appear in the letter?
//      We normalise whitespace and ignore case so "Dear  Mr.\nSmith" still
//      matches "dear mr. smith".
//
//   2. Does the specific value (deadline / amount / phone) appear INSIDE
//      that quote as a whole value?
//      "$85" must NOT match "$850". The characters just before and
//      after the value must not make it part of a longer word or number.
//
//   3. Does the summary or a step contain a number that is NOT in the letter?
//      We extract every digit sequence (with optional currency prefix and
//      decimal part) from the AI text and check each one against the full
//      letter text.
//
// All checks are synchronous and self-contained — no state, no side effects.

import Foundation

// ─────────────────────────────────────────────
// MARK: – Result types
// ─────────────────────────────────────────────

/// The outcome of checking one piece of information.
enum FactCheckStatus: Equatable {
    /// The value was found in the letter at the stated quote.
    case confirmed
    /// The quote was not found in the letter, or the value was not inside the quote.
    case unconfirmed
}

/// The result of checking one action's facts.
struct CheckedAction: Equatable {
    /// Whether the quote actually appears in the letter text.
    var quoteStatus: FactCheckStatus
    /// Whether the deadline appears in the quote as a whole value (nil if no deadline).
    var deadlineStatus: FactCheckStatus?
    /// Whether the amount appears in the quote as a whole value (nil if no amount).
    var amountStatus: FactCheckStatus?
    /// Numbers mentioned in the step that could not be found in the letter.
    var flaggedNumbers: [String]
}

/// The result of checking the phone number fact.
struct CheckedPhone: Equatable {
    var quoteStatus: FactCheckStatus
    var numberStatus: FactCheckStatus?
    /// The line in the letter that proves the number, for "See it in the letter".
    var evidence: String
}

/// The complete fact-check result for one letter explanation.
struct FactCheckResult: Equatable {
    /// One entry per action, index-aligned with LetterExplanation.actions.
    var actions: [CheckedAction]
    /// Fact-check for the phone number, or nil if the explanation has none.
    var phone: CheckedPhone?
    /// Numbers in the summary that couldn't be found in the letter.
    var flaggedSummaryNumbers: [String]
}

// ─────────────────────────────────────────────
// MARK: – FactChecker
// ─────────────────────────────────────────────

struct FactChecker {

    // ── Public entry point ────────────────────────────────────────

    /// Check every fact in an explanation against the letter's pages.
    /// - Parameters:
    ///   - explanation: The AI-produced explanation to verify.
    ///   - pages:       The raw OCR text of each page (joined for searching).
    /// - Returns: A FactCheckResult with statuses for every claim.
    static func check(explanation: LetterExplanation, pages: [String]) -> FactCheckResult {
        // Join pages into one searchable string.
        let letterText = pages.joined(separator: "\n")

        // Check each action.
        let checkedActions = explanation.actions.map { action in
            checkAction(action, in: letterText)
        }

        // Check the phone number if present.
        let checkedPhone = explanation.phoneNumber.map { phone in
            checkPhone(phone, in: letterText)
        }

        // Flag numbers in the summary that aren't in the letter.
        let summaryFlagged = flaggedNumbers(in: explanation.summary, letterText: letterText)

        return FactCheckResult(
            actions: checkedActions,
            phone: checkedPhone,
            flaggedSummaryNumbers: summaryFlagged
        )
    }

    // ── Action checking ───────────────────────────────────────────

    private static func checkAction(_ action: LetterAction, in letterText: String) -> CheckedAction {
        // 1. Does the quote appear in the letter?
        let quoteStatus = checkQuote(action.quote, in: letterText)

        // 2. Does the deadline appear as a whole value inside the quote?
        let deadlineStatus: FactCheckStatus? = action.deadline.map { deadline in
            guard quoteStatus == .confirmed else { return .unconfirmed }
            return checkValueInQuote(deadline, quote: action.quote)
        }

        // 3. Does the amount appear as a whole value inside the quote?
        let amountStatus: FactCheckStatus? = action.amount.map { amount in
            guard quoteStatus == .confirmed else { return .unconfirmed }
            return checkValueInQuote(amount, quote: action.quote)
        }

        // 4. Are there numbers in the step that don't appear in the letter?
        let flagged = flaggedNumbers(in: action.step, letterText: letterText)

        return CheckedAction(
            quoteStatus: quoteStatus,
            deadlineStatus: deadlineStatus,
            amountStatus: amountStatus,
            flaggedNumbers: flagged
        )
    }

    // ── Phone checking ────────────────────────────────────────────

    private static func checkPhone(_ phone: LetterPhoneNumber, in letterText: String) -> CheckedPhone {
        let quoteStatus = checkQuote(phone.quote, in: letterText)
        let numberStatus: FactCheckStatus? = {
            guard quoteStatus == .confirmed else { return .unconfirmed }
            return checkValueInQuote(phone.number, quote: phone.quote)
        }()
        if numberStatus == .confirmed {
            return CheckedPhone(quoteStatus: quoteStatus, numberStatus: .confirmed,
                                evidence: phone.quote)
        }
        // The AI sometimes gives the right number with a wrong quote. The number
        // is still a fact if the letter itself has it, so look for it there.
        if let line = lineWithPhoneNumber(phone.number, in: letterText) {
            return CheckedPhone(quoteStatus: quoteStatus, numberStatus: .confirmed, evidence: line)
        }
        return CheckedPhone(quoteStatus: quoteStatus, numberStatus: .unconfirmed, evidence: "")
    }

    /// Finds the line that contains a phone number. Compares only the digits,
    /// because "(800) 555-0142" and "800-555-0142" are the same number.
    static func lineWithPhoneNumber(_ number: String, in letterText: String) -> String? {
        let wanted = number.filter(\.isNumber)
        guard wanted.count >= 7 else { return nil }
        // Phone-like pieces of text: digits joined by spaces, dots, dashes or brackets.
        let pattern = "\\+?[(]?\\d[\\d ().\\-/]{5,}\\d"
        for line in letterText.components(separatedBy: .newlines) {
            var rest = line[...]
            while let range = rest.range(of: pattern, options: .regularExpression) {
                if rest[range].filter(\.isNumber) == wanted {
                    return line.trimmingCharacters(in: .whitespaces)
                }
                rest = rest[range.upperBound...]
            }
        }
        return nil
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Core checks
    // ─────────────────────────────────────────────────────────────

    /// Returns .confirmed if `quote` is non-empty and appears (case- and
    /// whitespace-insensitively) in `letterText`.
    static func checkQuote(_ quote: String, in letterText: String) -> FactCheckStatus {
        let normalisedQuote = normalise(quote)
        guard !normalisedQuote.isEmpty else { return .unconfirmed }
        let normalisedLetter = normalise(letterText)
        return normalisedLetter.contains(normalisedQuote) ? .confirmed : .unconfirmed
    }

    /// Returns .confirmed if `value` appears as a whole value inside `quote`.
    /// "Whole value" means it isn't part of a longer word or number,
    /// so "$85" does NOT match inside "$850".
    static func checkValueInQuote(_ value: String, quote: String) -> FactCheckStatus {
        let normalisedValue = normalise(value)
        let normalisedQuote = normalise(quote)
        guard !normalisedValue.isEmpty, !normalisedQuote.isEmpty else { return .unconfirmed }
        return containsWholeValue(normalisedValue, in: normalisedQuote) ? .confirmed : .unconfirmed
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Flagged-number detection
    // ─────────────────────────────────────────────────────────────

    /// Find every number token in `text` (e.g. "$808.00", "14", "2024")
    /// and return any that do NOT appear as a whole value in `letterText`.
    static func flaggedNumbers(in text: String, letterText: String) -> [String] {
        let tokens = extractNumberTokens(from: text)
        let normLetter = normalise(letterText)
        return tokens.filter { token in
            // "$808" and "$808.00" are the same amount, so try both.
            var spellings = [normalise(token)]
            if token.hasSuffix(".00") {
                spellings.append(String(token.dropLast(3)))
            } else if !token.contains(".") {
                spellings.append(token + ".00")
            }
            return !spellings.contains {
                containsWholeValue($0, in: normLetter, allowLetters: true)
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Helpers
    // ─────────────────────────────────────────────────────────────

    /// Collapse multiple whitespace characters (including newlines and tabs)
    /// into a single space and lowercase everything.
    /// This makes quote matching resilient to OCR whitespace differences.
    static func normalise(_ text: String) -> String {
        text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .lowercased()
    }

    /// True if `value` appears in `text` on its own, not as part of a longer
    /// word or number.
    ///
    /// A full stop or comma only counts as part of a number when a digit is on
    /// its other side. So "2024" matches in "2024." but "$850" does not match
    /// in "$850.99".
    ///
    /// Examples (already normalised):
    ///   containsWholeValue("$85", in: "pay $850.00")            → false
    ///   containsWholeValue("$850.00", in: "pay $850.00 today")  → true
    ///   containsWholeValue("december 14", in: "by december 14.") → true
    ///
    /// - Parameter allowLetters: true lets a number touch a letter, as in "8h45".
    static func containsWholeValue(_ value: String,
                                   in text: String,
                                   allowLetters: Bool = false) -> Bool {
        guard !value.isEmpty else { return false }

        var searchRange = text.startIndex..<text.endIndex

        while let range = text.range(of: value, options: .literal, range: searchRange) {
            let before = text[..<range.lowerBound].suffix(2)
            let after  = text[range.upperBound...].prefix(2)

            if !continues(next: before.last, beyond: before.dropLast().last, allowLetters: allowLetters),
               !continues(next: after.first, beyond: after.dropFirst().first, allowLetters: allowLetters) {
                return true
            }

            // Move past this match and keep searching.
            searchRange = range.upperBound..<text.endIndex
        }
        return false
    }

    /// Does the character next to a match make it part of something longer?
    private static func continues(next: Character?,
                                  beyond: Character?,
                                  allowLetters: Bool) -> Bool {
        guard let next else { return false }
        if next.isNumber { return true }
        if next.isLetter { return !allowLetters }
        if next == "." || next == "," { return beyond?.isNumber ?? false }
        return false
    }

    /// Extract standalone number tokens from text.
    /// A token is an optional currency symbol followed by digits, with an
    /// optional decimal part: e.g. "$808.00", "2024", "15".
    private static func extractNumberTokens(from text: String) -> [String] {
        // Pattern: optional currency symbol, digits, optional .digits
        let pattern = "[\\$€£]?\\d+(?:[.,]\\d+)*"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        return matches.map { nsText.substring(with: $0.range) }
    }
}
