// Views/Scanning/DocumentScannerView.swift
// Wraps VNDocumentCameraViewController (from VisionKit) for use in SwiftUI.
//
// ── Why we wrap UIKit here ─────────────────────────────────────────────────
// VNDocumentCameraViewController is Apple's built-in document scanner that
// automatically detects page edges, corrects perspective, and returns clean
// images.  It's a UIKit class, so we bridge it into SwiftUI with
// UIViewControllerRepresentable.
//
// ── Simulator note ────────────────────────────────────────────────────────
// The camera is not available in the Simulator.
// VNDocumentCameraViewController.isSupported returns false there.
// We check this flag and hide the "Scan" button in the home screen when false.
// ──────────────────────────────────────────────────────────────────────────

import SwiftUI
import UIKit
import VisionKit

// MARK: – Result type

/// What the scanner hands back to the caller.
enum ScanResult {
    case success([UIImage])   // One UIImage per scanned page
    case cancelled
    case failed(Error)
}

// MARK: – SwiftUI wrapper

struct DocumentScannerView: UIViewControllerRepresentable {

    /// Called when scanning finishes (success, cancel, or error).
    var completion: (ScanResult) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController,
                                context: Context) {
        // Nothing to update – the camera view manages itself.
    }

    // MARK: – Coordinator

    /// The Coordinator is an Objective-C delegate that bridges scanner events
    /// back into our Swift completion closure.
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {

        let completion: (ScanResult) -> Void

        init(completion: @escaping (ScanResult) -> Void) {
            self.completion = completion
        }

        /// Called when the user finishes scanning one or more pages.
        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFinishWith scan: VNDocumentCameraScan
        ) {
            // Collect every page as a UIImage.
            var images: [UIImage] = []
            for page in 0..<scan.pageCount {
                images.append(scan.imageOfPage(at: page))
            }
            completion(.success(images))
        }

        /// Called if the user taps Cancel.
        func documentCameraViewControllerDidCancel(
            _ controller: VNDocumentCameraViewController
        ) {
            completion(.cancelled)
        }

        /// Called if something goes wrong with the camera.
        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFailWithError error: Error
        ) {
            completion(.failed(error))
        }
    }
}

// MARK: – Availability helper

extension VNDocumentCameraViewController {
    /// True when a physical camera is available (false in the Simulator).
    static var isScanningSupported: Bool {
        VNDocumentCameraViewController.isSupported
    }
}
