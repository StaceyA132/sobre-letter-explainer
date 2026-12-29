// Services/MailStatus.swift
// Works out the short line under a letter on Home, such as "$808.00 due Dec 14".
//
// It only uses a date or amount that the fact checker found in the letter.
// This is plain Swift, with no AI.

import Foundation

struct MailStatus: Equatable {

    /// The words to show, for example "$808.00 due Dec 14".
    var text: String
    /// True if the date has passed or is within 7 days.
    var isUrgent: Bool
}

extension MailStatus {

    init(explanation: LetterExplanation,
         pages: [String],
         today: Date = Date(),
         calendar: Calendar = .current) {

        let result = FactChecker.check(explanation: explanation, pages: pages)

        // The same deadline as the "Do this by" card: the first confirmed one.
        guard let index = explanation.actions.indices.first(where: {
                  result.actions[$0].deadlineStatus == .confirmed
              }),
              let deadline = explanation.actions[index].deadline else {
            switch explanation.actions.count {
            case 0:         text = "Nothing to do"
            case 1:         text = "1 thing to do"
            case let count: text = "\(count) things to do"
            }
            isUrgent = false
            return
        }

        let amount = result.actions[index].amountStatus == .confirmed
            ? explanation.actions[index].amount
            : nil

        // If we can't read the date for certain, show it as the letter wrote it.
        guard let date = Self.date(from: deadline, calendar: calendar) else {
            text = Self.sentence(amount: amount, verb: "due", day: deadline)
            isUrgent = false
            return
        }

        let daysLeft = calendar.dateComponents([.day],
                                               from: calendar.startOfDay(for: today),
                                               to: calendar.startOfDay(for: date)).day ?? 0
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: today)
        let day = Self.formatter(sameYear ? "MMM d" : "MMM d, yyyy", calendar: calendar)
            .string(from: date)

        text = Self.sentence(amount: amount, verb: daysLeft < 0 ? "was due" : "due", day: day)
        isUrgent = daysLeft <= 7
    }

    /// "$808.00 due Dec 14", or "Due Dec 14" when there is no amount.
    private static func sentence(amount: String?, verb: String, day: String) -> String {
        if let amount { return "\(amount) \(verb) \(day)" }
        return verb == "due" ? "Due \(day)" : "Was due \(day)"
    }

    // ─────────────────────────────────────────────
    // MARK: – Dates
    // ─────────────────────────────────────────────

    /// Reads dates like "December 14, 2024". It skips dates like 03/04/2025,
    /// because that is March 4 in some countries and April 3 in others.
    static func date(from text: String, calendar: Calendar = .current) -> Date? {
        let tidy = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        for format in ["MMMM d, yyyy", "MMM d, yyyy", "d MMMM yyyy", "d MMM yyyy", "yyyy-MM-dd"] {
            if let date = formatter(format, calendar: calendar).date(from: tidy),
               calendar.component(.year, from: date) >= 2000 {
                return date
            }
        }
        return nil
    }

    /// Finds the date in a sentence like "Please pay $808.00 by December 14, 2024".
    /// Used when the AI quoted the right sentence but left the deadline empty.
    static func dueDate(inQuote quote: String) -> String? {
        let month = "(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*"
        let pattern = "\\b(?:by|due(?: date| on| by)?:?)\\s+(\(month)\\s+\\d{1,2},\\s+\\d{4})\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: quote, range: NSRange(quote.startIndex..., in: quote)),
              let range = Range(match.range(at: 1), in: quote) else { return nil }
        return String(quote[range])
    }

    private static func formatter(_ format: String, calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter
    }
}
