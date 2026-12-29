// Views/Home/SampleLetterPickerView.swift
// A sheet that lets the user pick one of the three bundled sample letters.

import SwiftUI

struct SampleLetter: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let filename: String   // Name in Resources/SampleLetters/ (without extension)
    let flagEmoji: String
}

struct SampleLetterPickerView: View {
    
    var onSelect: (String) -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    private let samples: [SampleLetter] = [
        SampleLetter(
            title: "Hospital bill",
            description: "A patient statement from Valley General Hospital.",
            filename: "sample_hospital_bill",
            flagEmoji: "🏥"
        ),
        SampleLetter(
            title: "Benefits renewal (Spanish)",
            description: "A renewal notice for health benefits with a deadline.",
            filename: "sample_benefits_renewal_es",
            flagEmoji: "🇪🇸"
        ),
        SampleLetter(
            title: "School notice (French)",
            description: "A school trip permission slip with no payment required.",
            filename: "sample_school_notice_fr",
            flagEmoji: "🇫🇷"
        )
    ]
    
    var body: some View {
        NavigationStack {
            List(samples) { sample in
                Button {
                    guard let text = loadSampleText(filename: sample.filename) else { return }
                    onSelect(text)
                    dismiss()
                } label: {
                    HStack(spacing: 14) {
                        Text(sample.flagEmoji)
                            .font(.largeTitle)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(sample.title)
                                .font(.airmailBody(.subheadline).weight(.semibold))
                                .foregroundStyle(Color.airmailText)
                            Text(sample.description)
                                .font(.airmailBody(.caption))
                                .foregroundStyle(Color.airmailMuted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.airmailMuted)
                    }
                    .padding(.vertical, 6)
                }
                .accessibilityLabel(sample.title)
                .accessibilityHint(sample.description)
            }
            .navigationTitle("Sample letters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    // MARK: – Helpers

    // Tries the SampleLetters subfolder first, then the flat bundle root.
    // Filesystem-synced Xcode projects may copy resources without the subfolder.
    static func loadText(filename: String) -> String? {
        let url = Bundle.main.url(forResource: filename, withExtension: "txt",
                                  subdirectory: "SampleLetters")
               ?? Bundle.main.url(forResource: filename, withExtension: "txt")
        guard let url, let text = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        return text
    }

    private func loadSampleText(filename: String) -> String? {
        guard let text = Self.loadText(filename: filename) else { return nil }
        // Give the bill an upcoming due date, so "Add to calendar" can be tried.
        return filename == "sample_hospital_bill" ? SampleDates.movedForward(text) : text
    }
}
