//
//  SpeechService.swift
//  DictionaryApp
//
//  Speaks Chinese with the free system voices (AVSpeechSynthesizer): no
//  network, no extra cost. The voice and the speed come from the settings.
//

import AVFoundation
import Combine
import SwiftUI

@MainActor
final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = SpeechService()

    /// The text being spoken now; the speaker buttons use it to show their state.
    @Published private(set) var speakingText: String?

    private let synthesizer = AVSpeechSynthesizer()
    private var currentUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: What to say

    /// A headword such as «爱 / 愛» or «你好（问候）»: first variant, Han characters only.
    static func speakableWord(_ raw: String?) -> String? {
        guard var text = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        if let cut = text.firstIndex(where: { "/／;；,，、|（(".contains($0) }) {
            text = String(text[..<cut])
        }
        let han = String(text.unicodeScalars.filter { InkFont.isChinese($0) && $0.properties.isIdeographic })
        return han.isEmpty ? nil : han
    }

    /// A sentence keeps its punctuation, which gives the voice its pauses.
    static func speakableSentence(_ raw: String?) -> String? {
        guard let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty,
              text.unicodeScalars.contains(where: { $0.properties.isIdeographic }) else { return nil }
        return String(text.prefix(400))
    }

    // MARK: Voices

    /// Chinese voices installed on this iPhone, the best ones first.
    static func chineseVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("zh") }
            .sorted {
                if $0.quality != $1.quality { return $0.quality.rawValue > $1.quality.rawValue }
                if $0.language != $1.language { return $0.language < $1.language }
                return $0.name < $1.name
            }
    }

    static func voice(for identifier: String) -> AVSpeechSynthesisVoice? {
        if !identifier.isEmpty, let chosen = AVSpeechSynthesisVoice(identifier: identifier) { return chosen }
        let mainland = chineseVoices().filter { $0.language == "zh-CN" }
        return mainland.first ?? chineseVoices().first ?? AVSpeechSynthesisVoice(language: "zh-CN")
    }

    static func displayName(of voice: AVSpeechSynthesisVoice) -> String {
        let region: String
        switch voice.language {
        case "zh-CN": region = "материковый Китай"
        case "zh-TW": region = "Тайвань"
        case "zh-HK": region = "Гонконг"
        default: region = voice.language
        }
        let quality: String
        switch voice.quality {
        case .premium: quality = ", премиум"
        case .enhanced: quality = ", улучшенный"
        default: quality = ""
        }
        return "\(voice.name) · \(region)\(quality)"
    }

    // MARK: Speaking

    func isSpeaking(_ text: String) -> Bool { speakingText == text }

    /// Tapping the same speaker again stops the voice.
    func toggle(_ text: String) {
        if speakingText == text { stop() } else { speak(text) }
    }

    func speak(_ text: String) {
        let defaults = UserDefaults.standard
        let storedRate = defaults.object(forKey: WenSettings.speechRateKey) as? Double
        speak(text,
              rate: storedRate ?? WenSettings.defaultSpeechRate,
              voiceID: defaults.string(forKey: WenSettings.speechVoiceKey) ?? "")
    }

    func speak(_ text: String, rate: Double, voiceID: String) {
        synthesizer.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.voice(for: voiceID)
        let clamped = min(max(Float(rate), AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.rate = clamped
        utterance.preUtteranceDelay = 0.05

        activateAudioSession()
        currentUtterance = utterance
        speakingText = text
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        finish(nil)
    }

    private func finish(_ utterance: AVSpeechUtterance?) {
        // A newer utterance has already replaced this one: leave its state alone.
        if let utterance, utterance !== currentUtterance { return }
        currentUtterance = nil
        speakingText = nil
        // AVAudioSession calls can block, so they never run on the main thread.
        Self.audioQueue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private static let audioQueue = DispatchQueue(label: "wen.speech.audio-session", qos: .userInitiated)

    /// Plays even with the silent switch on and lowers other audio while speaking.
    /// The synthesizer itself activates the session when it starts.
    private func activateAudioSession() {
        Self.audioQueue.async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
    }

    // MARK: AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            if let current = self.currentUtterance, ObjectIdentifier(current) == id { self.finish(current) }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            if let current = self.currentUtterance, ObjectIdentifier(current) == id { self.finish(current) }
        }
    }
}

// MARK: - Button

/// 🔊 button: speaks the text, tap again to stop.
struct SpeakButton: View {
    let text: String
    var width: CGFloat = 44

    @ObservedObject private var speech = SpeechService.shared

    var body: some View {
        let active = speech.isSpeaking(text)
        Button {
            speech.toggle(text)
        } label: {
            Image(systemName: active ? "speaker.wave.3.fill" : "speaker.wave.2")
                .font(.system(size: 18))
                .foregroundStyle(active ? Ink.cinnabar : Ink.ink)
                .frame(width: width, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(active ? "Остановить озвучку" : "Озвучить")
    }
}

extension Entry {
    /// What the voice reads for this word; nil for Russian headwords.
    var speakableText: String? {
        isRussianHeadword ? nil : SpeechService.speakableWord(hanzi)
    }
}
