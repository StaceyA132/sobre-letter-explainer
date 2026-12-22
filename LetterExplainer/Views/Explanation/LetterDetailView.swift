// Views/Explanation/LetterDetailView.swift
// "Your letter" screen – shows the AI explanation in a readable format.
//
// Design spec:
//  • Letter type badge + sender name at the top
//  • "Do this by" card with a thin red/white/blue stripe (airmail style)
//  • "What it says" – summary paragraph
//  • "What to do" – numbered action steps
//  • Disclaimer at the bottom
//  • Every fact is labelled "Not checked yet" (the fact-checker comes later)

import SwiftUI

struct LetterDetailView: View {

    let letter: Letter

    // We decode the stored JSON once and keep it in state.
    @State private var explanation: LetterExplanation?
    @State private var decodeError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // ── Type + sender ──────────────────────────────────
                if let exp = explanation {
                    typeSenderHeader(exp)
                    
                    // ── Do this by card (first deadline action) ────
                    if let firstDeadline = exp.actions.first(where: { $0.deadline != nil }) {
                        doThisByCard(action: firstDeadline)
                    }

                    // ── What it says ───────────────────────────────
                    sectionCard(title: "What it says", systemImage: "text.quote") {
                        Text(exp.summary)
                            .font(.airmailBody(.body))
                            .foregroundStyle(Color.airmailText)
                        uncheckedBadge()
                    }

                    // ── What to do ─────────────────────────────────
                    sectionCard(title: "What to do", systemImage: "checklist") {
                        VStack(alignment: .leading, spacing: 16) {
                            ForEach(Array(exp.actions.enumerated()), id: \.offset) { index, action in
                                actionRow(number: index + 1, action: action)
                            }
                        }
                    }

                    // ── Phone number ───────────────────────────────
                    if let phone = exp.phoneNumber {
                        phoneCard(phone)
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

                // ── Disclaimer ─────────────────────────────────────
                disclaimerView
            }
            .padding()
        }
        .background(Color.airmailBackground.ignoresSafeArea())
        .navigationTitle("Your letter")
        .navigationBarTitleDisplayMode(.large)
        .onAppear(perform: loadExplanation)
    }

    // ─────────────────────────────────────────────────────────────
    // MARK: – Sub-views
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

    /// Airmail-stripe "Do this by" card – visible when there is a deadline.
    @ViewBuilder
    private func doThisByCard(action: LetterAction) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Thin airmail stripe: red | white | blue
            HStack(spacing: 0) {
                Color.airmailRed
                Color.white
                Color.airmailBlue
            }
            .frame(height: 5)
            .clipShape(
                .rect(topLeadingRadius: 16, topTrailingRadius: 16)
            )

            VStack(alignment: .leading, spacing: 8) {
                Label("Do this by", systemImage: "calendar.badge.exclamationmark")
                    .font(.airmailBody(.subheadline).weight(.semibold))
                    .foregroundStyle(Color.airmailRed)

                if let deadline = action.deadline {
                    Text(deadline)
                        .font(.airmailHeading(.title3))
                        .foregroundStyle(Color.airmailText)
                    uncheckedBadge()
                }

                Text(action.step)
                    .font(.airmailBody(.subheadline))
                    .foregroundStyle(Color.airmailMuted)
            }
            .padding(14)
            .background(Color.airmailCard)
            .clipShape(
                .rect(bottomLeadingRadius: 16, bottomTrailingRadius: 16)
            )
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.airmailBorder, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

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

    @ViewBuilder
    private func actionRow(number: Int, action: LetterAction) -> some View {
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

                if let deadline = action.deadline {
                    Label("By \(deadline)", systemImage: "calendar")
                        .font(.airmailBody(.caption).weight(.semibold))
                        .foregroundStyle(Color.airmailRed)
                }
                if let amount = action.amount {
                    Label(amount, systemImage: "dollarsign.circle")
                        .font(.airmailBody(.caption))
                        .foregroundStyle(Color.airmailMuted)
                }

                // Quote from the original letter
                Text("“\(action.quote)”")
                    .font(.airmailBody(.caption))
                    .foregroundStyle(Color.airmailMuted)
                    .italic()

                uncheckedBadge()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(number): \(action.step)")
    }

    @ViewBuilder
    private func phoneCard(_ phone: LetterPhoneNumber) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "phone.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.airmailGreen)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(phone.number)
                    .font(.airmailBody(.body).weight(.semibold))
                    .foregroundStyle(Color.airmailText)
                Text("“\(phone.quote)”")
                    .font(.airmailBody(.caption))
                    .foregroundStyle(Color.airmailMuted)
                    .italic()
                uncheckedBadge()
            }
        }
        .padding(14)
        .airmailCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Phone number: \(phone.number)")
    }

    /// "Not checked yet" label – every AI-produced fact carries this badge.
    @ViewBuilder
    private func uncheckedBadge() -> some View {
        Label("Not checked yet", systemImage: "clock.badge.questionmark")
            .font(.airmailBody(.caption2))
            .foregroundStyle(Color.airmailMuted)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(Color.airmailBorder.opacity(0.5))
            )
    }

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
    // MARK: – Data loading
    // ─────────────────────────────────────────────────────────────

    private func loadExplanation() {
        guard let data = letter.explanationJSON else { return }
        do {
            explanation = try LetterExplanation.decode(from: data)
        } catch {
            decodeError = "Could not read the saved explanation."
        }
    }
}
