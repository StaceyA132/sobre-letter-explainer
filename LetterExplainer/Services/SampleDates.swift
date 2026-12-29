// Services/SampleDates.swift
// The sample hospital bill was written with dates in 2024. This moves them
// forward, so the sample is due in about 3 weeks and "Add to calendar" can be tried.

import Foundation

enum SampleDates {

    /// Moves every full date, such as "December 14, 2024", by the same number of days,
    /// so the due date is 21 days from today. Other numbers stay as they are.
    static func movedForward(_ text: String,
                             today: Date = Date(),
                             calendar: Calendar = .current) -> String {
        guard let dueText = MailStatus.dueDate(inQuote: text),
              let due = MailStatus.date(from: dueText, calendar: calendar),
              let newDue = calendar.date(byAdding: .day, value: 21, to: calendar.startOfDay(for: today)),
              let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: due), to: newDue).day
        else { return text }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "MMMM d, yyyy"

        return text.replacing(/[A-Z][a-z]+ \d{1,2}, \d{4}/) { match in
            let old = String(match.output)
            guard let date = MailStatus.date(from: old, calendar: calendar),
                  let moved = calendar.date(byAdding: .day, value: days, to: date) else { return old }
            return formatter.string(from: moved)
        }
    }
}
