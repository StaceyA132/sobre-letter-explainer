// Services/TextReader.swift
// Turns scanned page images into plain text using Apple's Vision framework.
//
// ── How Vision OCR works ───────────────────────────────────────────────────
// Vision is Apple's on-device computer-vision library.
// RecognizeDocumentsRequest (new in iOS 26 / macOS 15 era) is specifically
// designed for multi-page documents.  Under the hood it runs a neural-network
// text recogniser entirely on the device – no data ever leaves the phone.
//
// We feed it a CGImage and it returns a list of recognised text blocks that
// we join into a single string per page.
// ──────────────────────────────────────────────────────────────────────────

import Foundation
import Vision
import UIKit

/// Errors that TextReader can throw.
enum TextReaderError: LocalizedError {
    case noTextFound
    case recognitionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noTextFound:
            return "No text could be found on this page."
        case .recognitionFailed(let detail):
            return "Text recognition failed: \(detail)"
        }
    }
}

/// Converts one UIImage (a scanned page) into a String of recognised text.
actor TextReader {

    // We keep one shared instance for the whole app.
    static let shared = TextReader()
    private init() {}

    // ─────────────────────────────────────────────────────────────
    // MARK: – Public API
    // ─────────────────────────────────────────────────────────────

    /// Recognise text in a single image.
    /// - Parameter image: A scanned page as a UIImage.
    /// - Returns: The recognised text, or throws TextReaderError.
    func recogniseText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw TextReaderError.recognitionFailed("Could not get CGImage from UIImage.")
        }
        return try await recognise(cgImage: cgImage)
    }

    /// Recognise text across multiple page images.
    /// Returns one String per page (index aligned with input array).
    func recogniseText(inPages images: [UIImage]) async throws -> [String] {
        // Run pages concurrently for speed, preserving order.
        try await withThrowingTaskGroup(of: (Int, String).self) { group in
            for (index, image) in images.enumerated() {
                group.addTask {
                    let text = try await self.recogniseText(in: image)
                    return (index, text)
                }
            }
            var results = [(Int, String)]()
            for try await result in group {
                results.append(result)
            }
            // Sort to restore original page order.
            return results.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Private implementation
    // ─────────────────────────────────────────────────────────────

    private func recognise(cgImage: CGImage) async throws -> String {
        // RecognizeDocumentsRequest is Vision's high-accuracy document scanner.
        // It's optimised for dense, multi-column text like bills and letters.
        var request = RecognizeDocumentsRequest()

        // .accurate is slower but much better on small fonts and mixed scripts.
        request.recognitionLevel = .accurate

        // Let Vision pick the language automatically from the image – we'll
        // confirm / override it in LanguageDetector after getting the string.
        request.automaticallyDetectsLanguage = true

        // Perform the request on the CGImage.
        let handler = ImageRequestHandler(cgImage)
        let results: [RecognizedDocumentObservation]

        do {
            results = try await handler.perform(request)
        } catch {
            throw TextReaderError.recognitionFailed(error.localizedDescription)
        }

        // Join all recognised blocks into one string, separated by newlines.
        let text = results
            .flatMap { $0.recognizedText }  // Each observation contains text blocks
            .map { $0.string }
            .joined(separator: "\n")

        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw TextReaderError.noTextFound
        }

        return text
    }
}
