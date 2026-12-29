// Services/DueDateEvent.swift
// Works out the calendar event for a letter's due date: its title, day and alerts.
//
// It only uses a date and amount that the fact checker found in the letter.
// Calendars can sync to other places, so nothing else from the letter goes in.

import Foundation

struct DueDateEvent: Equatable {

    /// For example "$808.00 due: Valley General Hospital".
    var title: String
    /// The due date. The event lasts all day.
    var day: Date
    /// When to remind the person, in seconds after the day begins.
    /// A negative number is before the due date.
    var alerts: [TimeInterval]

    static let note = "Added from Sobre. Check the letter first."

    private static let nineAM: TimeInterval = 9 * 60 * 60
    private static let threeDays: TimeInterval = 3 * 24 * 60 * 60
}

extension DueDateEvent {

    /// Nil when no due date was confirmed, when we can't read it for certain,
    /// or when it has already passed.
    init?(explanation: LetterExplanation,
          pages: [String],
          now: Date = Date(),
          calendar: Calendar = .current) {

        let result = FactChecker.check(explanation: explanation, pages: pages)

        // The same deadline as the "Do this by" card: the first confirmed one.
        guard let index = explanation.actions.indices.first(where: {
                  result.actions[$0].deadlineStatus == .confirmed
              }),
              let deadline = explanation.actions[index].deadline,
              let date = MailStatus.date(from: deadline, calendar: calendar) else { return nil }

        day = calendar.startOfDay(for: date)
        guard day >= calendar.startOfDay(for: now) else { return nil }

        if result.actions[index].amountStatus == .confirmed,
           let amount = explanation.actions[index].amount {
            title = "\(amount) due: \(explanation.senderName)"
        } else {
            title = "Due: \(explanation.senderName)"
        }

        // 9 AM three days before, and 9 AM on the day. Skip any that have passed.
        let start = day
        alerts = [Self.nineAM - Self.threeDays, Self.nineAM].filter {
            start.addingTimeInterval($0) > now
        }
    }
}
