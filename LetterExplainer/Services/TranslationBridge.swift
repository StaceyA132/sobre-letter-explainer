// Services/TranslationBridge.swift
// Connects Apple's Translation framework to the rest of the app.
//
// Apple only hands out a translation session through a SwiftUI view, because it
// may need to ask the person before downloading a language. This class lets any
// code ask for a translation. The view shows the question if there is one.

import SwiftUI
import Translation

@MainActor
@Observable
final class TranslationBridge {

    /// HomeView watches this. Changing it starts a translation.
    private(set) var configuration: TranslationSession.Configuration?

    private var texts: [String] = []
    private var waiting: CheckedContinuation<[String], Error>?
    /// Goes up with each request, so an old answer can't be used for a new one.
    private var requestNumber = 0

    /// Translates the texts and returns them in the same order.
    func translate(_ texts: [String],
                   from source: AppLanguage,
                   to target: AppLanguage) async throws -> [String] {
        // A new request replaces one that is still running.
        requestNumber += 1
        finish(.failure(CancellationError()))

        return try await withCheckedThrowingContinuation { continuation in
            self.texts = texts
            waiting = continuation
            if var next = configuration {
                next.source = source.localeLanguage
                next.target = target.localeLanguage
                next.invalidate()
                configuration = next
            } else {
                configuration = .init(source: source.localeLanguage,
                                      target: target.localeLanguage)
            }
        }
    }

    /// Called by the view once Apple gives it a session.
    func run(_ session: TranslationSession) async {
        guard waiting != nil else { return }
        let number = requestNumber
        let requests = texts.map { TranslationSession.Request(sourceText: $0) }
        do {
            let responses = try await session.translations(from: requests)
            if number == requestNumber { finish(.success(responses.map(\.targetText))) }
        } catch {
            if number == requestNumber { finish(.failure(error)) }
        }
    }

    private func finish(_ result: Result<[String], Error>) {
        waiting?.resume(with: result)
        waiting = nil
    }
}
