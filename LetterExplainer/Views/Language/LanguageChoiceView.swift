// Views/Language/LanguageChoiceView.swift
// The button and list for choosing the language you read explanations in.

import SwiftUI

/// Shows the chosen language. Tapping it opens the list.
struct LanguageChoiceButton: View {

    @AppStorage("myLanguage") private var myLanguageID = AppLanguage.phoneLanguage.id
    @State private var showList = false

    var body: some View {
        Button {
            showList = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "globe")
                Text("Explain in")
                Text(AppLanguage(id: myLanguageID).ownName).fontWeight(.semibold)
                Image(systemName: "chevron.down").font(.caption.weight(.semibold))
            }
            .font(.airmailBody(.subheadline))
            .foregroundStyle(Color.airmailBlue)
            .frame(minHeight: 44)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Choose the language for your explanations")
        .sheet(isPresented: $showList) {
            LanguageListView(selectedID: $myLanguageID)
        }
    }
}

/// A searchable list, with each language written in its own name.
private struct LanguageListView: View {

    @Binding var selectedID: String

    @Environment(\.dismiss) private var dismiss
    @State private var languages: [AppLanguage] = []
    @State private var search = ""

    private var matches: [AppLanguage] {
        guard !search.isEmpty else { return languages }
        return languages.filter {
            $0.ownName.localizedStandardContains(search)
                || $0.englishName.localizedStandardContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List(matches) { language in
                Button {
                    selectedID = language.id
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(language.ownName)
                                .font(.airmailBody(.body))
                                .foregroundStyle(Color.airmailText)
                            Text(language.englishName)
                                .font(.airmailBody(.caption))
                                .foregroundStyle(Color.airmailMuted)
                        }
                        Spacer()
                        if language.id == selectedID {
                            Image(systemName: "checkmark").foregroundStyle(Color.airmailBlue)
                        }
                    }
                }
                .accessibilityAddTraits(language.id == selectedID ? .isSelected : [])
            }
            .overlay {
                if languages.isEmpty {
                    ProgressView()
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search, prompt: "Search languages")
            .navigationTitle("Choose your language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task { languages = await Translator.availableLanguages() }
        }
    }
}
