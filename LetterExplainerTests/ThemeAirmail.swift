// Theme/Airmail.swift
// Sobre – design tokens for the whole app.
//
// All colours have both a light and a dark variant so iOS can flip
// automatically when the user switches Dark Mode.
// "New York" (UIFontTextStyleSerif) is the system serif used for headings;
// everything else uses the default San Francisco system font.

import SwiftUI

// ─────────────────────────────────────────────
// MARK: – Colour palette
// ─────────────────────────────────────────────

extension Color {
    // Page / sheet backgrounds
    static let airmailBackground   = Color("airmailBackground")   // #F3F7FB / #0D1117
    static let airmailCard         = Color("airmailCard")         // #FFFFFF  / #1C2128
    static let airmailBorder       = Color("airmailBorder")       // #D5E0EC  / #2D3748

    // Brand
    static let airmailBlue         = Color("airmailBlue")         // #1D5FB8  / #4A90D9
    static let airmailRed          = Color("airmailRed")          // #C22F3A  / #E05561
    static let airmailGreen        = Color("airmailGreen")        // #24724F  / #3CB371

    // Typography
    static let airmailText         = Color("airmailText")         // #16263F  / #E6EDF3
    static let airmailMuted        = Color("airmailMuted")        // #52637A  / #8B949E
}

// ─────────────────────────────────────────────
// MARK: – Typography helpers
// ─────────────────────────────────────────────

extension Font {
    /// New York serif, respects Dynamic Type.
    static func airmailHeading(_ style: Font.TextStyle = .title) -> Font {
        .system(style, design: .serif).weight(.semibold)
    }

    /// Regular system font, respects Dynamic Type.
    static func airmailBody(_ style: Font.TextStyle = .body) -> Font {
        .system(style)
    }
}

// ─────────────────────────────────────────────
// MARK: – Button style
// ─────────────────────────────────────────────

/// A large, accessible button that is always at least 56 pt tall.
struct AirmailButtonStyle: ButtonStyle {
    var background: Color = .airmailBlue
    var foreground: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.airmailBody(.body).weight(.semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(background)
                    .opacity(configuration.isPressed ? 0.85 : 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == AirmailButtonStyle {
    static var airmail: AirmailButtonStyle { AirmailButtonStyle() }
    static func airmail(background: Color, foreground: Color = .white) -> AirmailButtonStyle {
        AirmailButtonStyle(background: background, foreground: foreground)
    }
}

// ─────────────────────────────────────────────
// MARK: – Card modifier
// ─────────────────────────────────────────────

struct AirmailCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.airmailCard)
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.airmailBorder, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func airmailCard() -> some View {
        modifier(AirmailCardModifier())
    }
}
