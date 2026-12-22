// Views/ReviewText/ReviewTextView.swift
// Shows the recognised text next to thumbnail images of each page so the
// user can verify accuracy, correct mistakes, and confirm the language.

import SwiftUI
import UIKit
import NaturalLanguage

struct ReviewTextView: View {

    // ── Inputs from the previous step ─────────────────────────────
    let pages: [UIImage]      // Scanned page images (for reference)
    let recognisedText: [String]  // One string per page from Vision OCR

    // ── Callback when the user is happy ───────────────────────────
    var onConfirm: (_ pages: [String], _ languageCode: String) -> Void
    var onRescan:  () -> Void

    // ── Local state ───────────────────────────────────────────────
    @State private var editedPages: [String]
    @State private var selectedPageIndex = 0
    @State private var languageHypotheses: [LanguageHypothesis] = []
    @State private var selectedLanguage: LanguageHypothesis?
    @State private var showLanguagePicker = false
    @State private var isDetectingLanguage = false

    init(pages: [UIImage],
         recognisedText: [String],
         onConfirm: @escaping ([String], String) -> Void,
         onRescan: @escaping () -> Void) {
        self.pages           = pages
        self.recognisedText  = recognisedText
        self.onConfirm       = onConfirm
        self.onRescan        = onRescan
        // Seed the editable copies from the OCR output.
        _editedPages = State(initialValue: recognisedText)
    }

    var body: some View {
        Group {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // ── Page selector (if more than one page) ──────
                    if pages.count > 1 {
                        pageScrollStrip
                    }

                    // ── Page image preview ─────────────────────────
                    if let image = pages[safe: selectedPageIndex] {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(Color.airmailBorder, lineWidth: 1)
                            )
                            .accessibilityLabel("Scanned image, page \(selectedPageIndex + 1)")
                            .padding(.horizontal)
                    }

                    // ── Editable text ──────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Page \(selectedPageIndex + 1) text", systemImage: "text.alignleft")
                            .font(.airmailBody(.subheadline).weight(.semibold))
                            .foregroundStyle(Color.airmailText)
                            .padding(.horizontal)

                        TextEditor(text: $editedPages[selectedPageIndex])
                            .font(.airmailBody(.body))
                            .foregroundStyle(Color.airmailText)
                            .frame(minHeight: 200)
                            .padding(10)
                            .background(Color.airmailCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.airmailBorder, lineWidth: 1)
                            )
                            .padding(.horizontal)
                            .accessibilityLabel("Editable text for page \(selectedPageIndex + 1)")
                    }

                    // ── Language detection card ────────────────────
                    languageCard
                        .padding(.horizontal)

                    // ── Action buttons ────────────────────────────
                    VStack(spacing: 12) {
                        Button("Use this text") {
                            confirm()
                        }
                        .buttonStyle(.airmail)
                        .padding(.horizontal)
                        .accessibilityHint("Sends the text to Sobre for explanation")

                        Button("Scan again") {
                            onRescan()
                        }
                        .buttonStyle(.airmail(background: Color.airmailCard, foreground: Color.airmailBlue))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.airmailBorder, lineWidth: 1)
                                .padding(.horizontal)
                        )
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 32)
                }
                .padding(.top)
            }
            .background(Color.airmailBackground.ignoresSafeArea())
            .navigationTitle("Check the text")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            await detectLanguage()
        }
        .sheet(isPresented: $showLanguagePicker) {
            LanguagePickerView(
                hypotheses: languageHypotheses,
                selected: selectedLanguage
            ) { chosen in
                selectedLanguage = chosen
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Sub-views
    // ─────────────────────────────────────────────────────────────

    private var pageScrollStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(pages.indices, id: \.self) { index in
                    Button {
                        selectedPageIndex = index
                    } label: {
                        Image(uiImage: pages[index])
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(
                                        selectedPageIndex == index
                                            ? Color.airmailBlue
                                            : Color.airmailBorder,
                                        lineWidth: selectedPageIndex == index ? 2 : 1
                                    )
                            )
                    }
                    .accessibilityLabel("Page \(index + 1)")
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if isDetectingLanguage {
                HStack {
                    ProgressView()
                    Text("Detecting language…")
                        .font(.airmailBody(.subheadline))
                        .foregroundStyle(Color.airmailMuted)
                }
            } else if let lang = selectedLanguage {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("This letter is in")
                            .font(.airmailBody(.caption))
                            .foregroundStyle(Color.airmailMuted)
                        Text(lang.displayName)
                            .font(.airmailBody(.subheadline).weight(.semibold))
                            .foregroundStyle(Color.airmailText)
                    }
                    Spacer()
                    Button("Change") {
                        showLanguagePicker = true
                    }
                    .font(.airmailBody(.subheadline).weight(.medium))
                    .foregroundStyle(Color.airmailBlue)
                }
            }
        }
        .padding(14)
        .airmailCard()
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Helpers
    // ─────────────────────────────────────────────────────────────

    private func detectLanguage() async {
        isDetectingLanguage = true
        let combined = editedPages.joined(separator: " ")
        let hypotheses = await LanguageDetector.shared.supportedHypotheses(from: combined)
        languageHypotheses = hypotheses
        selectedLanguage = hypotheses.first
        isDetectingLanguage = false
    }

    private func confirm() {
        let code = selectedLanguage?.code.rawValue ?? "und"
        onConfirm(editedPages, code)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: – Language picker sheet
// ─────────────────────────────────────────────────────────────

struct LanguagePickerView: View {
    let hypotheses: [LanguageHypothesis]
    let selected: LanguageHypothesis?
    var onSelect: (LanguageHypothesis) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(hypotheses) { hypothesis in
                Button {
                    onSelect(hypothesis)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(hypothesis.displayName)
                                .font(.airmailBody(.body))
                                .foregroundStyle(Color.airmailText)
                            Text(hypothesis.code.rawValue)
                                .font(.airmailBody(.caption))
                                .foregroundStyle(Color.airmailMuted)
                        }
                        Spacer()
                        if hypothesis.id == selected?.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.airmailBlue)
                        }
                    }
                }
            }
            .navigationTitle("Choose language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: – Safe array subscript
// ─────────────────────────────────────────────────────────────

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
