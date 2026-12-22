// Views/Explanation/LetterDetailView.swift
// "Your letter" screen – shows the AI explanation with fact-check results.
//
// Every AI-produced fact is now either:
//   ✅ Confirmed  – the quote was found in the letter and the value matches.
//                   Shows a green check and a "See it in the letter" button.
//   ⚠️ Unconfirmed – the quote or value could not be verified.
//                   Shows a warning message; the unconfirmed value is hidden.
//
// The fact checker (FactChecker.swift) runs synchronously on .onAppear.
// No network, no AI — pure string matching against the letter pages.

import SwiftUI

struct LetterDetailView: View {

    let letter: Letter

    @State private var explanation: LetterExplanation?
    @State private var checkResult: FactCheckResult?
    @State private var decodeError: String?

    // For the "See it in the letter" sheet
    @State private var highlightedQuote: HighlightedQuote?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let exp = explanation, let result = checkResult {
                    typeSenderHeader(exp)
                    doThisByCardIfConfirmed(exp: exp, result: result)
                    summaryCard(exp: exp, result: result)
                    actionsCard(exp: exp, result: result)
                    if let phone = exp.phoneNumber,
                       let phoneResult = result.phone {
                        phoneCard(phone, result: phoneResult)
                    }
                } else if let error = decodeError {
                    ContentUnavailableView(
                        "Could not load explanation",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else {
                    ProgressView("Loading…")
                        .frame(maxWidth: .infinity, minHeight: 200)
                }
                disclaimerView
            }
            .padding()
        }
        .background(Color.airmailBackground.ignoresSafeArea())
        .navigationTitle("Your letter")
        .navigationBarTitleDisplayMode(.large)
        .onAppear(perform: loadAndCheck)
        .sheet(item: $highlightedQuote) { quote in
            LetterTextView(pages: letter.pages, highlight: quote.text)
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Header
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func typeSenderHeader(_ exp: LetterExplanation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: exp.letterType.systemImage)
                    .foregroundStyle(Color.airmailBlue)
                Text(exp.letterType.displayName.uppercased())
                    .font(.airmailBody(.caption).weight(.bold))
                    .foregroundStyle(Color.airmailBlue)
                    .kerning(1.2)
            }
            Text(exp.sender)
                .font(.airmailHeading(.title2))
                .foregroundStyle(Color.airmailText)
        }
        .padding(.top, 4)
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – "Do this by" card
    // Only shown when the deadline has been confirmed in the letter.
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func doThisByCardIfConfirmed(exp: LetterExplanation,
                                          result: FactCheckResult) -> some View {
        // Find the first action whose deadline is confirmed in the letter.
        if let index = exp.actions.indices.first(where: {
               result.actions[$0].deadlineStatus == .confirmed
           }),
           let deadline = exp.actions[index].deadline {
            doThisByCard(deadline: deadline,
                         step: exp.actions[index].step,
                         quote: exp.actions[index].quote)
        }
    }

    @ViewBuilder
    private func doThisByCard(deadline: String, step: String, quote: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Thin airmail stripe: red | white | blue
            HStack(spacing: 0) {
                Color.airmailRed
                Color.white
                Color.airmailBlue
            }
            .frame(height: 5)
            .clipShape(.rect(topLeadingRadius: 16, topTrailingRadius: 16))

            VStack(alignment: .leading, spacing: 8) {
                Label("Do this by", systemImage: "calendar.badge.exclamationmark")
                    .font(.airmailBody(.subheadline).weight(.semibold))
                    .foregroundStyle(Color.airmailRed)

                Text(deadline)
                    .font(.airmailHeading(.title3))
                    .foregroundStyle(Color.airmailText)

                confirmedBadge(quote: quote)

                Text(step)
                    .font(.airmailBody(.subheadline))
                    .foregroundStyle(Color.airmailMuted)
            }
            .padding(14)
            .background(Color.airmailCard)
            .clipShape(.rect(bottomLeadingRadius: 16, bottomTrailingRadius: 16))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.airmailBorder, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – "What it says" card
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func summaryCard(exp: LetterExplanation, result: FactCheckResult) -> some View {
        sectionCard(title: "What it says", systemImage: "text.quote") {
            Text(exp.summary)
                .font(.airmailBody(.body))
                .foregroundStyle(Color.airmailText)

            if !result.flaggedSummaryNumbers.isEmpty {
                flaggedNumbersWarning(numbers: result.flaggedSummaryNumbers)
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – "What to do" card
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func actionsCard(exp: LetterExplanation, result: FactCheckResult) -> some View {
        sectionCard(title: "What to do", systemImage: "checklist") {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(exp.actions.enumerated()), id: \.offset) { index, action in
                    if index < result.actions.count {
                        actionRow(number: index + 1,
                                  action: action,
                                  actionResult: result.actions[index])
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func actionRow(number: Int,
                           action: LetterAction,
                           actionResult: CheckedAction) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Step number circle
            Text("\(number)")
                .font(.airmailBody(.subheadline).weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.airmailBlue))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(action.step)
                    .font(.airmailBody(.body))
                    .foregroundStyle(Color.airmailText)

                // Flagged numbers in the step text
                if !actionResult.flaggedNumbers.isEmpty {
                    flaggedNumbersWarning(numbers: actionResult.flaggedNumbers)
                }

                // Deadline — only show if confirmed
                if let deadline = action.deadline {
                    if actionResult.deadlineStatus == .confirmed {
                        Label("By \(deadline)", systemImage: "calendar")
                            .font(.airmailBody(.caption).weight(.semibold))
                            .foregroundStyle(Color.airmailRed)
                    } else {
                        unconfirmedWarning(label: "Deadline")
                    }
                }

                // Amount — only show if confirmed
                if let amount = action.amount {
                    if actionResult.amountStatus == .confirmed {
                        Label(amount, systemImage: "dollarsign.circle")
                            .font(.airmailBody(.caption))
                            .foregroundStyle(Color.airmailMuted)
                    } else {
                        unconfirmedWarning(label: "Amount")
                    }
                }

                // Quote status
                if actionResult.quoteStatus == .confirmed {
                    confirmedBadge(quote: action.quote)
                } else {
                    unconfirmedWarning(label: "Quote")
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Phone number card
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func phoneCard(_ phone: LetterPhoneNumber, result: CheckedPhone) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "phone.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.airmailGreen)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                // Only show the number if it was confirmed
                if result.numberStatus == .confirmed {
                    Text(phone.number)
                        .font(.airmailBody(.body).weight(.semibold))
                        .foregroundStyle(Color.airmailText)
                    confirmedBadge(quote: phone.quote)
                } else {
                    unconfirmedWarning(label: "Phone number")
                }
            }
        }
        .padding(14)
        .airmailCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            result.numberStatus == .confirmed
                ? "Phone number: \(phone.number)"
                : "Phone number could not be confirmed"
        )
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Reusable badge views
    // ─────────────────────────────────────────────────────────────

    /// Green confirmed badge + "See it in the letter" button.
    @ViewBuilder
    private func confirmedBadge(quote: String) -> some View {
        HStack(spacing: 6) {
            Label("Confirmed", systemImage: "checkmark.circle.fill")
                .font(.airmailBody(.caption2).weight(.semibold))
                .foregroundStyle(Color.airmailGreen)

            Button("See it in the letter") {
                highlightedQuote = HighlightedQuote(text: quote)
            }
            .font(.airmailBody(.caption2))
            .foregroundStyle(Color.airmailBlue)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color.airmailGreen.opacity(0.1)))
    }

    /// Warning shown when a fact could not be confirmed.
    /// Does NOT show the unconfirmed value — the user must check the letter.
    @ViewBuilder
    private func unconfirmedWarning(label: String) -> some View {
        Label("I couldn't confirm this. Please look at the letter.",
              systemImage: "exclamationmark.triangle.fill")
            .font(.airmailBody(.caption2))
            .foregroundStyle(Color.airmailRed)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color.airmailRed.opacity(0.08)))
            .accessibilityLabel("\(label) could not be confirmed. Please check the letter.")
    }

    /// Warning shown when a number in the AI text isn't in the letter.
    @ViewBuilder
    private func flaggedNumbersWarning(numbers: [String]) -> some View {
        let list = numbers.joined(separator: ", ")
        Label("I couldn't find \(list) in the letter. Please check.",
              systemImage: "exclamationmark.triangle.fill")
            .font(.airmailBody(.caption2))
            .foregroundStyle(Color.airmailRed)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color.airmailRed.opacity(0.08)))
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Shared card shell
    // ─────────────────────────────────────────────────────────────

    @ViewBuilder
    private func sectionCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: systemImage)
                .font(.airmailHeading(.headline))
                .foregroundStyle(Color.airmailText)
            content()
        }
        .padding(16)
        .airmailCard()
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Disclaimer
    // ─────────────────────────────────────────────────────────────

    private var disclaimerView: some View {
        Text("Sobre can make mistakes. It is not legal, medical or financial advice.")
            .font(.airmailBody(.footnote))
            .foregroundStyle(Color.airmailMuted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
            .padding(.bottom, 32)
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Data loading and fact checking
    // ─────────────────────────────────────────────────────────────

    private func loadAndCheck() {
        guard let data = letter.explanationJSON else { return }
        do {
            let exp     = try LetterExplanation.decode(from: data)
            let result  = FactChecker.check(explanation: exp, pages: letter.pages)
            explanation = exp
            checkResult = result
        } catch {
            decodeError = "Could not read the saved explanation."
        }
    }
}

/// The quote to highlight. Identifiable so the sheet always opens with it.
private struct HighlightedQuote: Identifiable {
    let id = UUID()
    let text: String
}

// ─────────────────────────────────────────────
// MARK: – Letter text viewer with highlight
// ─────────────────────────────────────────────

/// A sheet that shows the full letter text and scrolls to the highlighted quote.
struct LetterTextView: View {

    let pages: [String]
    let highlight: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                // Build an attributed string with the quote highlighted.
                Text(attributedText)
                    .font(.airmailBody(.body))
                    .foregroundStyle(Color.airmailText)
                    .padding()
            }
            .background(Color.airmailBackground.ignoresSafeArea())
            .navigationTitle("Letter text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var attributedText: AttributedString {
        let fullText = pages.joined(separator: "\n\n— Page break —\n\n")
        var result   = AttributedString(fullText)

        // Highlight every place the quote appears. The letter may break the quote
        // over two lines, so allow any spaces or line breaks between its words.
        let pattern = highlight
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .map { NSRegularExpression.escapedPattern(for: $0) }
            .joined(separator: "\\s+")

        guard !pattern.isEmpty else { return result }

        var searchStart = fullText.startIndex
        while searchStart < fullText.endIndex,
              let range = fullText.range(of: pattern,
                                         options: [.regularExpression, .caseInsensitive],
                                         range: searchStart..<fullText.endIndex) {
            if let attrRange = Range(range, in: result) {
                // SwiftUI AttributedString uses the SwiftUI attribute scope.
                result[attrRange].swiftUI.backgroundColor = Color.yellow.opacity(0.4)
                result[attrRange].swiftUI.foregroundColor  = Color.black
            }
            searchStart = range.upperBound
        }

        return result
    }
}
