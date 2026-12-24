import AVFoundation
import Foundation

@MainActor
final class SpeechService: NSObject, ObservableObject {
    static let shared = SpeechService()

    @Published var isSpeaking = false

    private let synthesizer = AVSpeechSynthesizer()
    private var continuations: [ObjectIdentifier: CheckedContinuation<Void, Never>] = [:]
    private var watchdogTasks: [ObjectIdentifier: Task<Void, Never>] = [:]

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
            resumeAllContinuations()
        }

        let utterance = makeUtterance(text: cleaned, language: language, slow: slow)
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    /// Async variant used by Driving Hands-Free Mode to wait cleanly until TTS finishes
    /// before opening the car microphone. Tracks each utterance individually so cancelling
    /// a prior utterance never prematurely resumes a new one, and includes a safety timeout.
    func speakAsync(_ text: String, language: String = "en", slow: Bool? = nil) async {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !Task.isCancelled else { return }

        configurePlaybackSession()

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            resumeAllContinuations()
        }

        let utterance = makeUtterance(text: cleaned, language: language, slow: slow)
        let key = ObjectIdentifier(utterance)

        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                if Task.isCancelled {
                    continuation.resume()
                    return
                }
                continuations[key] = continuation
                isSpeaking = true
                synthesizer.speak(utterance)

                // Safety watchdog so a dropped iOS Bluetooth callback can never freeze the loop
                let maxSeconds = max(9.0, Double(cleaned.count) * 0.25 + 6.0)
                watchdogTasks[key] = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: UInt64(maxSeconds * 1_000_000_000))
                    guard let self else { return }
                    self.resumeContinuation(for: key)
                }
            }
        } onCancel: {
            Task { @MainActor in
                SpeechService.shared.stop()
            }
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
            mode: .default,
            options: [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
        )
        try? session.setActive(true)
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
        utterance.preUtteranceDelay = 0.05
        return utterance
    }

    private func resumeContinuation(for key: ObjectIdentifier) {
        watchdogTasks.removeValue(forKey: key)?.cancel()
        if let cont = continuations.removeValue(forKey: key) {
            if continuations.isEmpty {
                isSpeaking = false
            }
            cont.resume()
        }
    }

    private func resumeAllContinuations() {
        let pendingTasks = watchdogTasks.values
        watchdogTasks.removeAll()
        for t in pendingTasks { t.cancel() }

        let pending = Array(continuations.values)
        continuations.removeAll()
        isSpeaking = false
        for cont in pending {
            cont.resume()
        }
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let key = ObjectIdentifier(utterance)
        Task { @MainActor in
            self.resumeContinuation(for: key)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let key = ObjectIdentifier(utterance)
        Task { @MainActor in
            self.resumeContinuation(for: key)
        }
    }
}
