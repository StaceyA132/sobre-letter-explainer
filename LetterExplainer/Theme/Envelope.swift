// Theme/Envelope.swift
// The pieces of the airmail look that more than one screen uses:
// the envelope colors, the slanted stripe and the envelope's flap.

import SwiftUI
import UIKit

extension Color {
    // Paper stays light in dark mode too, like the app icon.
    static let letterPaper = Color(red: 0.99, green: 0.99, blue: 1.00)
    static let letterInk = Color(red: 0.086, green: 0.149, blue: 0.247)
    static let envelopeFront = adaptive(light: UIColor(red: 0.95, green: 0.97, blue: 0.98, alpha: 1),
                                        dark: UIColor(red: 0.80, green: 0.85, blue: 0.90, alpha: 1))
    static let envelopeFold = adaptive(light: UIColor(red: 0.89, green: 0.93, blue: 0.96, alpha: 1),
                                       dark: UIColor(red: 0.73, green: 0.79, blue: 0.86, alpha: 1))
    static let envelopeFlap = adaptive(light: UIColor(red: 0.79, green: 0.86, blue: 0.94, alpha: 1),
                                       dark: UIColor(red: 0.43, green: 0.54, blue: 0.66, alpha: 1))
    static let envelopeEdge = adaptive(light: UIColor(red: 0.73, green: 0.81, blue: 0.90, alpha: 1),
                                       dark: UIColor(red: 0.56, green: 0.66, blue: 0.76, alpha: 1))

    /// The color at the top of Home, which fades into the page background.
    static let homeSky = adaptive(light: UIColor(red: 0.86, green: 0.91, blue: 0.96, alpha: 1),
                                  dark: UIColor(red: 0.09, green: 0.14, blue: 0.23, alpha: 1))

    static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// The slanted red, white and blue airmail stripe.
struct AirmailStripe: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))

            let width: CGFloat = 14
            let slant = size.height * 0.5
            let colors: [Color] = [.airmailRed, .airmailBlue]
            var x = -width
            var index = 0
            while x < size.width + slant {
                var piece = Path()
                piece.move(to: CGPoint(x: x + slant, y: 0))
                piece.addLine(to: CGPoint(x: x + slant + width, y: 0))
                piece.addLine(to: CGPoint(x: x + width, y: size.height))
                piece.addLine(to: CGPoint(x: x, y: size.height))
                piece.closeSubpath()
                context.fill(piece, with: .color(colors[index % 2]))
                x += width * 2
                index += 1
            }
        }
        .frame(height: 7)
        .accessibilityHidden(true)
    }
}

/// A triangle that points down.
struct FlapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
