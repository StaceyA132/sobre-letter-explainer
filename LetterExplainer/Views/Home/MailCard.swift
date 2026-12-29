// Views/Home/MailCard.swift
// One saved letter on Home, drawn like a piece of mail: who sent it, what's
// due, a postage stamp for the type of letter, and an airmail stripe.

import SwiftUI

struct MailCard: View {

    let letter: Letter

    var body: some View {
        let explanation = letter.explanationJSON.flatMap { try? LetterExplanation.decode(from: $0) }
        let type = explanation?.letterType ?? .other
        let name = explanation?.senderName ?? ""

        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name.isEmpty ? letter.displayTitle : name)
                        .font(.airmailHeading(.headline))
                        .foregroundStyle(Color.airmailText)
                        .lineLimit(2)
                    Text(type.displayName)
                        .font(.airmailBody(.footnote))
                        .foregroundStyle(Color.airmailMuted)
                    if let explanation {
                        statusLine(MailStatus(explanation: explanation, pages: letter.pages))
                            .padding(.top, 4)
                    }
                }
                .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                if letter.isDone {
                    DoneStamp().padding(.top, 16)
                }
                PostageStamp(type: type)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            AirmailStripe()
        }
        .background(Color.airmailCard)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.airmailBorder, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func statusLine(_ status: MailStatus) -> some View {
        if letter.isDone {
            Text("Nothing left to do")
                .font(.airmailBody(.footnote))
                .foregroundStyle(Color.airmailMuted)
        } else if status.isUrgent {
            Text(status.text)
                .font(.airmailBody(.footnote).weight(.semibold))
                .foregroundStyle(Color.airmailRed)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color.airmailRed.opacity(0.12)))
        } else {
            Text(status.text)
                .font(.airmailBody(.footnote).weight(.semibold))
                .foregroundStyle(Color.airmailText)
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Stamps
// ─────────────────────────────────────────────

/// A postage stamp with a picture for the type of letter.
private struct PostageStamp: View {

    let type: LetterType

    var body: some View {
        ZStack {
            StampShape()
                .fill(Color.letterPaper)
                .shadow(color: .black.opacity(0.35), radius: 1, y: 0.5)
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .padding(6)
            Image(systemName: symbol)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 54, height: 60)
        .rotationEffect(.degrees(2))
        .accessibilityHidden(true)
    }

    private var symbol: String {
        switch type {
        case .bill:       return "dollarsign"
        case .medical:    return "heart"
        case .government: return "building.columns"
        case .insurance:  return "shield"
        case .school:     return "graduationcap"
        case .legal:      return "doc.text"
        case .other:      return "envelope"
        }
    }

    private var color: Color {
        switch type {
        case .bill:       return Color(red: 0.18, green: 0.43, blue: 0.72)
        case .medical:    return Color(red: 0.76, green: 0.25, blue: 0.30)
        case .government: return Color(red: 0.15, green: 0.25, blue: 0.42)
        case .insurance:  return Color(red: 0.13, green: 0.47, blue: 0.53)
        case .school:     return Color(red: 0.17, green: 0.48, blue: 0.34)
        case .legal:      return Color(red: 0.42, green: 0.33, blue: 0.58)
        case .other:      return Color(red: 0.36, green: 0.44, blue: 0.54)
        }
    }
}

/// A rectangle with small round bites along its edges, like a real stamp.
private struct StampShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 2.2
        let columns = Int((rect.width / 6).rounded())
        let rows = Int((rect.height / 6).rounded())
        var bites = Path()

        func bite(x: CGFloat, y: CGFloat) {
            bites.addEllipse(in: CGRect(x: x - radius, y: y - radius,
                                        width: radius * 2, height: radius * 2))
        }
        for column in 0...columns {
            let x = rect.minX + rect.width * CGFloat(column) / CGFloat(columns)
            bite(x: x, y: rect.minY)
            bite(x: x, y: rect.maxY)
        }
        for row in 1..<rows {
            let y = rect.minY + rect.height * CGFloat(row) / CGFloat(rows)
            bite(x: rect.minX, y: y)
            bite(x: rect.maxX, y: y)
        }
        return Path(rect).subtracting(bites)
    }
}

/// The green ink stamp on a letter the person has handled.
struct DoneStamp: View {
    var body: some View {
        Text("DONE")
            .font(.system(size: 15, weight: .heavy))
            .kerning(2)
            .foregroundStyle(Color.airmailGreen)
            .fixedSize()
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.airmailGreen, lineWidth: 2.5)
            )
            .rotationEffect(.degrees(-10))
            .accessibilityLabel("Done")
    }
}
