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
import ImageIO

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
        // Photos often store "turn me sideways" as a separate note, so pass it on.
        return try await recognise(cgImage: cgImage,
                                   orientation: Self.cgOrientation(image.imageOrientation))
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

    private static func cgOrientation(_ o: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch o {
        case .up:            return .up
        case .down:          return .down
        case .left:          return .left
        case .right:         return .right
        case .upMirrored:    return .upMirrored
        case .downMirrored:  return .downMirrored
        case .leftMirrored:  return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default:    return .up
        }
    }

    private func recognise(cgImage: CGImage,
                           orientation: CGImagePropertyOrientation) async throws -> String {
        // RecognizeTextRequest is Vision's high-accuracy text recogniser,
        // optimised for dense text like bills and letters.
        var request = RecognizeTextRequest()

        // .accurate is slower but much better on small fonts and mixed scripts.
        request.recognitionLevel = .accurate

        // Let Vision pick the language automatically from the image – we'll
        // confirm / override it in LanguageDetector after getting the string.
        request.automaticallyDetectsLanguage = true

        // Perform the request on the CGImage.
        let handler = ImageRequestHandler(cgImage, orientation: orientation)
        let results: [RecognizedTextObservation]

        do {
            results = try await handler.perform(request)
        } catch {
            throw TextReaderError.recognitionFailed(error.localizedDescription)
        }

        // Each observation has a topCandidates list – we take the best one.
        // We join all blocks into one string, separated by newlines.
        let text = results
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")

        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw TextReaderError.noTextFound
        }

        return text
    }
}
