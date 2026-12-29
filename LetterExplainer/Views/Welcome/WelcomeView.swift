// Views/Welcome/WelcomeView.swift
// The animated welcome, shown every time the app starts.
//
// What happens, in order:
//   1. The greeting changes from language to language in the middle of the
//      screen, faster and faster. It starts with Spanish, not English.
//   2. The languages rush together into one big "Welcome".
//   3. The word turns into an envelope. It opens and a letter with the name
//      "Sobre" slides out.
//   4. The envelope moves up, and the language choice, the Start button and
//      the privacy sentence fade in. Start goes to Home.
//
// A tap during the animation jumps to the end.
// If Reduce Motion is on, everything simply fades in.
// VoiceOver reads the name and tagline, not every greeting.

import SwiftUI
import UIKit

struct WelcomeView: View {

    /// Called when the person taps Start.
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            ReducedMotionWelcome(onFinish: onFinish)
        } else {
            AnimatedWelcome(onFinish: onFinish)
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Animated version
// ─────────────────────────────────────────────

private struct AnimatedWelcome: View {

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
        VStack(spacing: 0) {
            stage
            WelcomeFooter(isShown: finaleShown, onFinish: onFinish)
        }
        .background(Color.welcomeSky.ignoresSafeArea())
        .contentShape(Rectangle())
        .onTapGesture { skipToEnd() }
        .task { await play() }
    }

    /// Where the words and the envelope appear. It fills the screen at first.
    /// When the footer comes in, it gets smaller and the envelope moves up.
    private var stage: some View {
        GeometryReader { space in
            let envelopeScale = min(1, space.size.height / (EnvelopeView.openHeight + 24))

            ZStack {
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
                    // The letter sticks out at the top, so move down to look centered.
                    .offset(y: finaleShown ? EnvelopeView.openOffset : 0)
                    .scaleEffect(envelopeShown ? envelopeScale : 0.3)
                    .opacity(envelopeShown ? 1 : 0)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Welcome to Sobre. Know what it says. Know what to do.")
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .frame(minHeight: 130)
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

    /// How long each greeting stays: 0.4 s for the first, 0.1 s for the rest.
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

        // 4. The envelope moves up and the footer fades in.
        withAnimation(.easeInOut(duration: 0.5)) { finaleShown = true }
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

    var onFinish: () -> Void
    @State private var visible = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 20) {
                Text("Bienvenidos · 欢迎 · أهلاً وسهلاً · Welcome")
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(Color.welcomeInk.opacity(0.75))
                    .accessibilityHidden(true)
                Text("Sobre")
                    .font(.system(.largeTitle, design: .serif).weight(.bold))
                    .foregroundStyle(Color.welcomeInk)
                    .accessibilityLabel("Welcome to Sobre")
                Text("Know what it says.\nKnow what to do.")
                    .font(.system(.subheadline))
                    .foregroundStyle(Color.welcomeInk.opacity(0.75))
            }
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, minHeight: 130, maxHeight: .infinity)

            WelcomeFooter(isShown: true, onFinish: onFinish)
        }
        .opacity(visible ? 1 : 0)
        .background(Color.welcomeSky.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeIn(duration: 0.6)) { visible = true }
        }
    }
}

// ─────────────────────────────────────────────
// MARK: – Language choice and Start button
// ─────────────────────────────────────────────

private struct WelcomeFooter: View {

    /// While false, the footer is invisible and takes up no space.
    var isShown: Bool
    var onFinish: () -> Void

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        // Exactly as tall as its content. It only scrolls if that doesn't fit,
        // for example with very large text on a small iPhone.
        ScrollView {
            VStack(spacing: 16) {
                Text("What language should I explain in?")
                    .font(.airmailHeading(.title3))
                    .foregroundStyle(Color.welcomeInk)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                LanguageGrid()
                Button("Start", action: onFinish)
                    .buttonStyle(.airmail)
                Text("Your letters stay on this phone.")
                    .font(.airmailBody(.footnote))
                    .foregroundStyle(Color.welcomeInk.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: isShown ? contentHeight : 0)
        .layoutPriority(1)
        .opacity(isShown ? 1 : 0)
        .allowsHitTesting(isShown)
        .accessibilityHidden(!isShown)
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

    /// The height with the letter out, and how far that is from being centered.
    static let openHeight: CGFloat = 275
    static let openOffset: CGFloat = 57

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
            .overlay(alignment: .bottom) { AirmailStripe() }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.envelopeEdge, lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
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
}

#Preview {
    WelcomeView(onFinish: {})
}
