// Views/Language/LanguageChoiceView.swift
// The button, grid and list for choosing the language you read explanations in.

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

/// Five languages and "More…", for the welcome screen.
struct LanguageGrid: View {

    @AppStorage("myLanguage") private var myLanguageID = AppLanguage.phoneLanguage.id
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var choices: [AppLanguage] = []
    @State private var showList = false

    /// True if the chosen language came from the full list.
    private var choseAnother: Bool { !choices.contains { $0.id == myLanguageID } }

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10),
                            count: typeSize.isAccessibilitySize ? 2 : 3)
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(choices) { language in
                button(language.ownName, isSelected: language.id == myLanguageID) {
                    myLanguageID = language.id
                }
            }
            // Shows the language picked from the full list, so it's never hidden.
            button(choseAnother ? AppLanguage(id: myLanguageID).ownName + "…" : "More…",
                   isSelected: choseAnother) {
                showList = true
            }
            .accessibilityHint("Shows every language")
        }
        .opacity(choices.isEmpty ? 0 : 1)
        .sheet(isPresented: $showList) {
            LanguageListView(selectedID: $myLanguageID)
        }
        .task {
            // Only worked out once, so the buttons never move while you tap.
            guard choices.isEmpty else { return }
            choices = AppLanguage.quickChoices(saved: AppLanguage(id: myLanguageID),
                                               available: await Translator.availableLanguages())
        }
    }

    private func button(_ title: String,
                        isSelected: Bool,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.airmailBody(.subheadline).weight(.semibold))
                .foregroundStyle(isSelected ? Color.airmailBlue : Color.airmailText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.airmailCard)
                        .strokeBorder(isSelected ? Color.airmailBlue : Color.airmailBorder,
                                      lineWidth: isSelected ? 2 : 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A searchable list, with each language written in its own name.
struct LanguageListView: View {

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
