// Views/Home/HomeView.swift

import SwiftUI
import UIKit
import SwiftData
import PhotosUI
import VisionKit
import Translation

@MainActor
struct HomeView: View {

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Letter.dateAdded, order: .reverse)]) private var letters: [Letter]

    @State private var navigationPath   = NavigationPath()
    @State private var showScanner      = false
    @State private var showSamplePicker = false
    @State private var showPhotoPicker  = false
    @State private var flowState: FlowState = .idle
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var errorMessage: String?
    @State private var translationBridge = TranslationBridge()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: 28) {
                    heroSection
                    recentLettersSection
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background {
                LinearGradient(colors: [.homeSky, .airmailBackground],
                               startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            }
            .navigationTitle("Sobre")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Letter.self) { letter in
                LetterDetailView(letter: letter)
            }
            .navigationDestination(for: FlowDestination.self) { dest in
                switch dest {
                case .reviewText(let pages, let images):
                    ReviewTextView(
                        pages: images,
                        recognisedText: pages,
                        onConfirm: { confirmedPages, languageCode in
                            Task { await startExplaining(pages: confirmedPages,
                                                         languageCode: languageCode) }
                        },
                        onRescan: {
                            navigationPath.removeLast()
                            // The simulator has no camera scanner.
                            showScanner = VNDocumentCameraViewController.isScanningSupported
                        }
                    )
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let msg = errorMessage { errorBanner(msg) }
            }
        }
        .environment(translationBridge)
        // Apple gives us a translation session here when the bridge asks for one.
        .translationTask(translationBridge.configuration) { session in
            await translationBridge.run(session)
        }
        .fullScreenCover(isPresented: $showScanner) {
            DocumentScannerView { result in
                showScanner = false
                handleScanResult(result)
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoPickerItem, matching: .images)
        .onChange(of: photoPickerItem) { _, item in
            guard let item else { return }
            Task { await handlePhotoPickerItem(item) }
        }
        .sheet(isPresented: $showSamplePicker) {
            SampleLetterPickerView { sampleText in
                showSamplePicker = false
                Task { await handleSampleText(sampleText) }
            }
        }
        .overlay {
            if case .processing(let message) = flowState {
                processingOverlay(message)
            }
        }
    }

    // MARK: – Sub-views

    private var heroSection: some View {
        VStack(spacing: 12) {
            Text("Know what it says.\nKnow what to do.")
                .font(.airmailHeading(.title3))
                .foregroundStyle(Color.airmailMuted)
                .frame(maxWidth: .infinity, alignment: .leading)

            LanguageChoiceButton()
                .padding(.top, 12)

            if VNDocumentCameraViewController.isScanningSupported {
                Button {
                    showScanner = true
                } label: {
                    Label("Scan a letter", systemImage: "doc.viewfinder")
                }
                .buttonStyle(.airmail)
                .accessibilityHint("Opens the camera scanner to scan your letter")
            }

            // Side by side, or stacked when the text is too large to fit.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { secondaryButtons }
                VStack(spacing: 10) { secondaryButtons }
            }
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var secondaryButtons: some View {
        secondaryButton("Choose a photo", systemImage: "photo") { showPhotoPicker = true }
            .accessibilityHint("Pick a photo of your letter from your photo library")
        secondaryButton("Try a sample", systemImage: "doc.text") { showSamplePicker = true }
            .accessibilityHint("See how Sobre works using a made-up letter")
    }

    private func secondaryButton(_ title: String,
                                 systemImage: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.airmailBody(.subheadline).weight(.semibold))
                .foregroundStyle(Color.airmailBlue)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.airmailCard)
                        .strokeBorder(Color.airmailBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var recentLettersSection: some View {
        if !letters.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your mail")
                    .font(.airmailHeading(.title2))
                    .foregroundStyle(Color.airmailText)
                    .accessibilityAddTraits(.isHeader)
                ForEach(letters) { letter in
                    letterRow(letter)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func letterRow(_ letter: Letter) -> some View {
        Button { navigationPath.append(letter) } label: {
            MailCard(letter: letter)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { withAnimation { letter.isDone.toggle() } } label: {
                Label(letter.isDone ? "Not done yet" : "Mark as done",
                      systemImage: letter.isDone ? "arrow.uturn.backward" : "checkmark")
            }
            Button(role: .destructive) { delete(letter: letter) } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func processingOverlay(_ message: String) -> some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView().tint(.white).scaleEffect(1.4)
                Text(message)
                    .font(.airmailBody(.subheadline))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(uiColor: .systemGray5).opacity(0.95))
            )
        }
    }

    @ViewBuilder
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.airmailRed)
            Text(message)
                .font(.airmailBody(.subheadline))
                .foregroundStyle(Color.airmailText)
            Spacer()
            Button { withAnimation { errorMessage = nil } } label: {
                Image(systemName: "xmark").foregroundStyle(Color.airmailMuted)
            }
        }
        .padding(14)
        .background(Color.airmailCard)
        .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.airmailBorder),
                 alignment: .top)
    }

    // MARK: – Flow handlers

    private func handleScanResult(_ result: ScanResult) {
        switch result {
        case .success(let images): Task { await runOCR(on: images) }
        case .cancelled:           break
        case .failed(let error):   show(error: "Scanning failed: \(error.localizedDescription)")
        }
    }

    private func runOCR(on images: [UIImage]) async {
        flowState = .processing("Reading your letter…")
        do {
            let pages = try await TextReader.shared.recogniseText(inPages: images)
            flowState = .idle
            navigationPath.append(FlowDestination.reviewText(pages: pages, images: images))
        } catch {
            flowState = .idle
            show(error: error.localizedDescription)
        }
    }

    private func handlePhotoPickerItem(_ item: PhotosPickerItem) async {
        flowState = .processing("Loading photo…")
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                throw NSError(domain: "Sobre", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "Could not load the photo."])
            }
            flowState = .processing("Reading your letter…")
            let pages = try await TextReader.shared.recogniseText(inPages: [image])
            flowState = .idle
            navigationPath.append(FlowDestination.reviewText(pages: pages, images: [image]))
        } catch {
            flowState = .idle
            show(error: error.localizedDescription)
        }
        photoPickerItem = nil
    }

    private func handleSampleText(_ text: String) async {
        navigationPath.append(FlowDestination.reviewText(pages: [text], images: []))
    }

    private func startExplaining(pages: [String], languageCode: String) async {
        flowState = .processing("Sobre is reading your letter…\nThis stays on your iPhone.")
        do {
            let explanation = try await ForeignLetterExplainer(
                translator: Translator(bridge: translationBridge)
            )
                .explain(pages: pages, languageCode: languageCode)
            let letter = Letter(pages: pages, languageCode: languageCode)
            letter.explanationJSON = try explanation.encoded()
            modelContext.insert(letter)
            try modelContext.save()
            flowState = .idle
            navigationPath = NavigationPath()
            navigationPath.append(letter)
        } catch let reason as ExplainerUnavailableReason {
            flowState = .idle
            show(error: reason.localizedDescription)
        } catch {
            flowState = .idle
            show(error: error.localizedDescription)
        }
    }

    private func delete(letter: Letter) { modelContext.delete(letter) }

    private func show(error message: String) {
        withAnimation { errorMessage = message }
        Task {
            try? await Task.sleep(for: .seconds(6))
            withAnimation { errorMessage = nil }
        }
    }
}

// MARK: – Supporting types

private enum FlowState: Equatable {
    case idle
    case processing(String)
}

enum FlowDestination: Hashable {
    case reviewText(pages: [String], images: [UIImage])

    func hash(into hasher: inout Hasher) {
        switch self {
        case .reviewText(let pages, _): hasher.combine(pages)
        }
    }

    static func == (lhs: FlowDestination, rhs: FlowDestination) -> Bool {
        switch (lhs, rhs) {
        case (.reviewText(let lp, _), .reviewText(let rp, _)): return lp == rp
        }
    }
}
