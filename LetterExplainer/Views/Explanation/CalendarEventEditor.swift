// Views/Explanation/CalendarEventEditor.swift
// Shows Apple's own "New Event" screen, already filled in.
//
// The person checks the event and taps Add, or cancels. Apple's screen does the
// saving, so Sobre never asks for access to the calendar and can't read it.

import EventKitUI
import SwiftUI

struct CalendarEventEditor: UIViewControllerRepresentable {

    let event: DueDateEvent
    /// Called when the screen should close. True if the event was saved.
    var onFinish: (Bool) -> Void

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let newEvent = EKEvent(eventStore: store)
        newEvent.title = event.title
        newEvent.isAllDay = true
        newEvent.startDate = event.day
        newEvent.endDate = event.day
        newEvent.notes = DueDateEvent.note
        newEvent.alarms = event.alerts.map { EKAlarm(relativeOffset: $0) }

        let editor = EKEventEditViewController()
        editor.eventStore = store
        editor.event = newEvent
        editor.editViewDelegate = context.coordinator
        return editor
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        private let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        func eventEditViewController(_ controller: EKEventEditViewController,
                                     didCompleteWith action: EKEventEditViewAction) {
            onFinish(action == .saved)
        }
    }
}
