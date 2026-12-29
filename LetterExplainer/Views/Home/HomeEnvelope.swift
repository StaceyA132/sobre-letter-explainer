// Views/Home/HomeEnvelope.swift
// The open envelope at the top of Home, with the tagline on the letter.

import SwiftUI

struct HomeEnvelope: View {

    private let width: CGFloat = 272
    private let frontHeight: CGFloat = 104

    var body: some View {
        // Back to front: the open flap, the letter, the envelope's front.
        ZStack(alignment: .top) {
            FlapShape()
                .fill(Color.envelopeFlap)
                .overlay(FlapShape().stroke(Color.envelopeEdge, lineWidth: 1.5))
                .frame(width: width, height: 70)
                .scaleEffect(x: 1, y: -1)
                .offset(y: 26)

            Text("Know what it says.\nKnow what to do.")
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .foregroundStyle(Color.letterInk)
                .multilineTextAlignment(.center)
                .padding(.top, 18)
                .frame(width: 238, height: 140, alignment: .top)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.letterPaper)
                        .stroke(Color.envelopeEdge, lineWidth: 1)
                )

            front.offset(y: 96)
        }
        .frame(width: width, height: 96 + frontHeight, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Know what it says. Know what to do.")
    }

    private var front: some View {
        let outline = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return ZStack(alignment: .bottom) {
            Color.envelopeFront
            FoldShape()
                .fill(Color.envelopeFold)
                .stroke(Color.envelopeEdge, lineWidth: 1)
            AirmailStripe()
        }
        .frame(width: width, height: frontHeight)
        .clipShape(outline)
        .overlay(outline.strokeBorder(Color.envelopeEdge, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 6)
    }
}

/// The fold on the front of an envelope: a triangle with a rounded top.
private struct FoldShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX - 26, y: rect.minY + 36))
        path.addQuadCurve(to: CGPoint(x: rect.midX + 26, y: rect.minY + 36),
                          control: CGPoint(x: rect.midX, y: rect.minY + 18))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    HomeEnvelope()
        .padding(40)
        .background(Color.homeSky)
}
