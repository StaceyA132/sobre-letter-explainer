// Views/Welcome/WelcomeView.swift
// The animated welcome, shown every time the app starts.
//
// What happens, in order:
//   1. The greeting changes from language to language in the middle of the
//      screen, faster and faster. It starts with Spanish, not English.
//   2. The languages rush together into one big "Welcome".
//   3. The word turns into an envelope. It opens and a letter with the name
//      "Sobre" slides out.
//   4. The privacy sentence, the language choice and the Continue button
//      fade in. This is only for the first time. After that, the app goes
//      to Home by itself.
//
// A tap jumps to the end, or to Home if it isn't the first time. If Reduce Motion is on, everything simply fades in.
// VoiceOver reads the name and tagline, not every greeting.

import SwiftUI
import UIKit

struct WelcomeView: View {

    /// True until the person has tapped Continue once.
    var isFirstTime: Bool

    /// Called when it's time to show Home.
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            ReducedMotionWelcome(isFirstTime: isFirstTime, onFinish: onFinish)
        } else {
            AnimatedWelcome(isFirstTime: isFirstTime, onFinish: onFinish)
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Animated version
// ─────────────────────────────────────────────

private struct AnimatedWelcome: View {

    var isFirstTime: Bool
    var onFinish: () -> Void

    private enum Phase {
        case greetings, bigWord, envelope
    }

    @State private var phase: Phase = .greetings
    @State private var greetingIndex = 0
    @State private var bigWordArrived = false
    @State private var envelopeShown = false
    @State private var flapOpen = false
    @State private var letterOut = false
    @State private var finaleShown = false
    @State private var skipped = false

    // No English here: "Welcome" is saved for the big word at the end.
    private let greetings = [
        "Bienvenidos", "Bienvenue", "Willkommen", "Benvenuti",
        "Boas-vindas", "Welkom", "Velkommen", "Välkommen", "Witamy",
        "Добро пожаловать", "Ласкаво просимо", "Hoş geldiniz", "Chào mừng",
        "Selamat datang", "欢迎", "歡迎", "ようこそ", "환영합니다",
        "ยินดีต้อนรับ", "स्वागत है", "أهلاً وسهلاً", "ברוכים הבאים"
    ]

    var body: some View {
        ZStack {
            Color.welcomeSky.ignoresSafeArea()

            if phase == .greetings {
                greeting
            }

            // The big word shrinks away while the envelope grows in its place.
            if phase != .greetings {
                Text("Welcome")
                    .font(.system(size: 54, weight: .bold, design: .serif))
                    .foregroundStyle(Color.welcomeInk)
                    .scaleEffect(envelopeShown ? 0.3 : (bigWordArrived ? 1 : 0.4))
                    .blur(radius: bigWordArrived ? 0 : 8)
                    .opacity(bigWordArrived && !envelopeShown ? 1 : 0)
                    .accessibilityHidden(true)
            }

            EnvelopeView(flapOpen: flapOpen, letterOut: letterOut)
                .scaleEffect(envelopeShown ? 1 : 0.3)
                .opacity(envelopeShown ? 1 : 0)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Welcome to Sobre. Know what it says. Know what to do.")

            VStack {
                Spacer()
                WelcomeFooter(onFinish: onFinish)
            }
            .opacity(finaleShown ? 1 : 0)
            .allowsHitTesting(finaleShown)
        }
        .contentShape(Rectangle())
        .onTapGesture { skipToEnd() }
        .task { await play() }
    }

    /// One greeting at a time. Changing the id makes SwiftUI slide the old word
    /// out while the new one slides in.
    private var greeting: some View {
        ZStack {
            Text(greetings[greetingIndex])
                .font(.system(size: 34, weight: .semibold, design: .serif))
                .foregroundStyle(Color.welcomeInk)
                .id(greetingIndex)
                .transition(.asymmetric(
                    insertion: .offset(y: 14).combined(with: .opacity),
                    removal: .offset(y: -14).combined(with: .opacity)
                ))
        }
        .accessibilityHidden(true)
    }

    // MARK: – The animation, step by step

    /// How long each greeting stays: 0.35 s at first, then faster and faster
    /// until it reaches 0.07 s.
    private func holdTime(for index: Int) -> Double {
        max(0.40 * pow(0.10, Double(index)), 0.10)
    }

    private func play() async {
        // 1. Rush through the languages.
        for index in greetings.indices.dropFirst() {
            let hold = holdTime(for: index - 1)
            guard await wait(hold) else { return }
            withAnimation(.easeOut(duration: min(hold, 0.18))) {
                greetingIndex = index
            }
        }
        guard await wait(0.07) else { return }

        // 2. They join into one big word, which stays for about a second.
        withAnimation(.easeOut(duration: 0.12)) { phase = .bigWord }
        guard await wait(0.05) else { return }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { bigWordArrived = true }
        guard await wait(1.8) else { return }

        // 3. The word turns into an envelope, which opens.
        phase = .envelope
        withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { envelopeShown = true }
        guard await wait(0.5) else { return }
        withAnimation(.easeInOut(duration: 0.4)) { flapOpen = true }
        guard await wait(0.35) else { return }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { letterOut = true }
        guard await wait(0.7) else { return }

        // 4. The privacy sentence and the button, or straight on to Home.
        guard isFirstTime else {
            guard await wait(0.6) else { return }
            skipped = true  // A late tap must not finish a second time.
            onFinish()
            return
        }
        withAnimation(.easeIn(duration: 0.4)) { finaleShown = true }
    }

    /// Waits, then says whether to carry on. False if the user tapped to skip
    /// or the screen went away.
    private func wait(_ seconds: Double) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(seconds))
        } catch {
            return false
        }
        return !skipped
    }

    private func skipToEnd() {
        guard !finaleShown, !skipped else { return }
        skipped = true
        guard isFirstTime else {
            onFinish()
            return
        }
        withAnimation(.easeOut(duration: 0.3)) {
            phase = .envelope
            bigWordArrived = true
            envelopeShown = true
            flapOpen = true
            letterOut = true
            finaleShown = true
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Reduce Motion version
// ─────────────────────────────────────────────

private struct ReducedMotionWelcome: View {

    var isFirstTime: Bool
    var onFinish: () -> Void
    @State private var visible = false

    var body: some View {
        ZStack {
            Color.welcomeSky.ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer()
                Text("Bienvenidos · 欢迎 · أهلاً وسهلاً · Welcome")
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(Color.welcomeInk.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .accessibilityHidden(true)
                Text("Sobre")
                    .font(.system(.largeTitle, design: .serif).weight(.bold))
                    .foregroundStyle(Color.welcomeInk)
                    .accessibilityLabel("Welcome to Sobre")
                Text("Know what it says.\nKnow what to do.")
                    .font(.system(.subheadline))
                    .foregroundStyle(Color.welcomeInk.opacity(0.75))
                    .multilineTextAlignment(.center)
                Spacer()
                if isFirstTime {
                    WelcomeFooter(onFinish: onFinish)
                }
            }
            .opacity(visible ? 1 : 0)
        }
        .task {
            guard !isFirstTime else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { onFinish() }
        }
        .onAppear {
            withAnimation(.easeIn(duration: 0.6)) { visible = true }
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Privacy sentence and button
// ─────────────────────────────────────────────

private struct WelcomeFooter: View {

    var onFinish: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Your letters stay on this phone.")
                .font(.airmailBody(.subheadline))
                .foregroundStyle(Color.welcomeInk.opacity(0.75))
                .multilineTextAlignment(.center)
            LanguageChoiceButton()
            Button("Continue", action: onFinish)
                .buttonStyle(.airmail)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 32)
    }
}

// ─────────────────────────────────────────────
// MARK: – Envelope
// ─────────────────────────────────────────────

/// Layers from back to front: the open flap, the letter, the envelope's front.
/// While the envelope is closed, the flap sits on top instead.
private struct EnvelopeView: View {

    var flapOpen: Bool
    var letterOut: Bool

    private let width: CGFloat = 260
    private let height: CGFloat = 160
    private let flapHeight: CGFloat = 88

    var body: some View {
        ZStack {
            flap.zIndex(flapOpen ? 0 : 3)
            letter.zIndex(1)
            front.zIndex(2)
        }
        .frame(width: width, height: height)
    }

    private var flap: some View {
        FlapShape()
            .fill(Color.envelopeFlap)
            .overlay(FlapShape().stroke(Color.envelopeEdge, lineWidth: 1.5))
            .frame(width: width, height: flapHeight)
            // Flipping it over its top edge opens the envelope.
            .scaleEffect(x: 1, y: flapOpen ? -1 : 1, anchor: .top)
            .frame(width: width, height: height, alignment: .top)
    }

    private var letter: some View {
        VStack(spacing: 6) {
            Text("Sobre")
                .font(.system(size: 40, weight: .bold, design: .serif))
                .foregroundStyle(Color.letterInk)
            Text("Know what it says.\nKnow what to do.")
                .font(.system(size: 15))
                .foregroundStyle(Color.letterInk.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
        .frame(width: 230, height: 150, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.letterPaper)
                .stroke(Color.envelopeEdge, lineWidth: 1)
        )
        .offset(y: letterOut ? -120 : 0)
        .opacity(flapOpen ? 1 : 0)
    }

    private var front: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.envelopeFront)
            .overlay(alignment: .bottom) { stripe }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.envelopeEdge, lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }

    /// The thin red, white and blue airmail stripe.
    private var stripe: some View {
        HStack(spacing: 0) {
            ForEach(0..<12, id: \.self) { index in
                [Color.airmailRed, Color.white, Color.airmailBlue, Color.white][index % 4]
            }
        }
        .frame(height: 7)
    }
}

/// A triangle that points down.
private struct FlapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// ─────────────────────────────────────────────
// MARK: – Colors
// ─────────────────────────────────────────────

private extension Color {
    /// Pale sky in light mode, deep navy in dark mode.
    static let welcomeSky = adaptive(light: UIColor(red: 0.86, green: 0.91, blue: 0.96, alpha: 1),
                                     dark: UIColor(red: 0.05, green: 0.08, blue: 0.14, alpha: 1))

    /// The same ink for every greeting, so the fast part never flashes colors.
    static let welcomeInk = adaptive(light: UIColor(red: 0.086, green: 0.149, blue: 0.247, alpha: 1),
                                     dark: UIColor(red: 0.86, green: 0.91, blue: 0.96, alpha: 1))

    // Paper stays light in dark mode too, like the app icon.
    static let letterPaper = Color(red: 0.99, green: 0.99, blue: 1.00)
    static let letterInk = Color(red: 0.086, green: 0.149, blue: 0.247)
    static let envelopeFront = adaptive(light: UIColor(red: 0.95, green: 0.97, blue: 0.98, alpha: 1),
                                        dark: UIColor(red: 0.80, green: 0.85, blue: 0.90, alpha: 1))
    static let envelopeFlap = adaptive(light: UIColor(red: 0.79, green: 0.86, blue: 0.94, alpha: 1),
                                       dark: UIColor(red: 0.43, green: 0.54, blue: 0.66, alpha: 1))
    static let envelopeEdge = adaptive(light: UIColor(red: 0.73, green: 0.81, blue: 0.90, alpha: 1),
                                       dark: UIColor(red: 0.56, green: 0.66, blue: 0.76, alpha: 1))

    static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

#Preview {
    WelcomeView(isFirstTime: true, onFinish: {})
}
