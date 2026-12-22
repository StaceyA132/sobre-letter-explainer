// Services/Speaker.swift
// Reads an explanation out loud, on the phone.

import AVFoundation
import Observation

@MainActor
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {

    private(set) var isSpeaking = false

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// False if the phone has no voice for this language.
    static func canSpeak(_ language: AppLanguage) -> Bool { voice(for: language) != nil }

    private static func voice(for language: AppLanguage) -> AVSpeechSynthesisVoice? {
        switch language.id {
        case "zh-Hans": return AVSpeechSynthesisVoice(language: "zh-CN")
        case "zh-Hant": return AVSpeechSynthesisVoice(language: "zh-TW")
        case "en":      return AVSpeechSynthesisVoice(language: "en-US")
        case "no":      return AVSpeechSynthesisVoice(language: "nb-NO")
        default:
            return AVSpeechSynthesisVoice.speechVoices().first {
                $0.language == language.id || $0.language.hasPrefix(language.id + "-")
            }
        }
    }

    func speak(_ parts: [String], in language: AppLanguage) {
        stop()
        guard let voice = Self.voice(for: language) else { return }
        // Play even when the ring switch is on silent.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        for part in parts where !part.isEmpty {
            let utterance = AVSpeechUtterance(string: part)
            utterance.voice = voice
            utterance.postUtteranceDelay = 0.3
            synthesizer.speak(utterance)
        }
        isSpeaking = true
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        // Several sentences wait in line, so check whether any are left.
        Task { @MainActor in
            if !self.synthesizer.isSpeaking { self.isSpeaking = false }
        }
    }
}
