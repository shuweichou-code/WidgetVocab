import AVFoundation
import Foundation

@MainActor
final class SpeechService: NSObject, ObservableObject {
    static let shared = SpeechService()

    @Published var isSpeaking = false

    private let synthesizer = AVSpeechSynthesizer()
    private var finishContinuations: [CheckedContinuation<Void, Never>] = []

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: String = "en", slow: Bool? = nil) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        configurePlaybackSession()

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = makeUtterance(text: cleaned, language: language, slow: slow)
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    /// Async variant used by Driving Hands-Free Mode to wait cleanly until TTS finishes
    /// before opening the car microphone.
    func speakAsync(_ text: String, language: String = "en", slow: Bool? = nil) async {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        configurePlaybackSession()

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            resumeAllContinuations()
        }

        await withCheckedContinuation { continuation in
            finishContinuations.append(continuation)
            let utterance = makeUtterance(text: cleaned, language: language, slow: slow)
            isSpeaking = true
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        resumeAllContinuations()
    }

    private func configurePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playAndRecord,
            mode: .spokenAudio,
            options: [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker, .duckOthers]
        )
        try? session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func makeUtterance(text: String, language: String, slow: Bool?) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        let localeCode: String
        switch language {
        case "ja":
            localeCode = "ja-JP"
        case "zh":
            localeCode = "zh-TW"
        default:
            localeCode = SharedStore.shared.speechAccent.rawValue
        }
        utterance.voice = AVSpeechSynthesisVoice(language: localeCode)
            ?? AVSpeechSynthesisVoice(language: language == "zh" ? "zh-TW" : (language == "ja" ? "ja-JP" : "en-US"))

        let useSlow = slow ?? SharedStore.shared.speechSlowMode
        utterance.rate = useSlow ? 0.36 : (language == "zh" ? 0.51 : 0.48)
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.04
        return utterance
    }

    private func resumeAllContinuations() {
        let pending = finishContinuations
        finishContinuations.removeAll()
        for cont in pending {
            cont.resume()
        }
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.resumeAllContinuations()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.resumeAllContinuations()
        }
    }
}
