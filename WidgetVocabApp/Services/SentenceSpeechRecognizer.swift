import AVFoundation
import Foundation
import Speech

struct ShadowingWordResult: Identifiable, Hashable {
    let id = UUID()
    let word: String
    let matched: Bool
}

/// Flexible on-device speech recognizer for Epop-style voice typing in Fill-in-the-Blank,
/// full-sentence Listening Shadowing evaluation, and Roleplay spoken responses.
@MainActor
final class SentenceSpeechRecognizer: ObservableObject {
    @Published var isListening = false
    @Published var transcript = ""
    @Published var errorMessage: String? = nil

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func start(language: String = "en") {
        stop()
        transcript = ""
        errorMessage = nil
        SpeechService.shared.stop()

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor in
                guard let self else { return }
                guard authStatus == .authorized else {
                    self.errorMessage = "請至 iPhone「設定 → WidgetVocab」開啟語音辨識權限。"
                    return
                }
                self.requestMicAndStart(language: language)
            }
        }
    }

    private func requestMicAndStart(language: String) {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.errorMessage = "請至 iPhone「設定 → WidgetVocab」開啟麥克風權限。"
                    return
                }
                self.beginRecognition(language: language)
            }
        }
    }

    private func beginRecognition(language: String) {
        let localeId = (language == "ja") ? "ja-JP" : SharedStore.shared.speechAccent.rawValue
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)),
              recognizer.isAvailable else {
            errorMessage = "此裝置目前無法使用語音辨識。"
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            self.recognitionRequest = request

            let inputNode = audioEngine.inputNode
            inputNode.removeTap(onBus: 0)
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        self.transcript = result.bestTranscription.formattedString
                    }
                    if error != nil && self.isListening {
                        self.stop()
                    }
                }
            }
        } catch {
            errorMessage = "無法啟動麥克風：\(error.localizedDescription)"
            stop()
        }
    }

    func stop() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
    }

    /// Transcribes a recorded WAV buffer on-device using SFSpeechRecognizer.
    /// Used as a seamless fallback when the user selects a text-only AI provider (Groq/OpenRouter/OpenAI)
    /// in Driving Mode, or if multimodal audio upload fails.
    static func transcribeWavData(_ wavData: Data, language: String = "en") async -> String? {
        guard !wavData.isEmpty else { return nil }
        let status = SFSpeechRecognizer.authorizationStatus()
        guard status == .authorized else { return nil }

        let localeId = (language == "ja") ? "ja-JP" : SharedStore.shared.speechAccent.rawValue
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId))
                ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable else {
            return nil
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("stt_fallback_\(UUID().uuidString).wav")
        do {
            try wavData.write(to: tempURL)
        } catch {
            return nil
        }

        return await withCheckedContinuation { continuation in
            var resumed = false
            let finish: @MainActor (String?) -> Void = { result in
                guard !resumed else { return }
                resumed = true
                try? FileManager.default.removeItem(at: tempURL)
                continuation.resume(returning: result)
            }

            let request = SFSpeechURLRecognitionRequest(url: tempURL)
            request.shouldReportPartialResults = false
            var task: SFSpeechRecognitionTask?
            task = recognizer.recognitionTask(with: request) { result, error in
                let isFinal = result?.isFinal ?? false
                let transcript = result?.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                let hasError = (error != nil)
                Task { @MainActor in
                    if isFinal {
                        finish((transcript?.isEmpty ?? true) ? nil : transcript)
                    } else if hasError {
                        finish(nil)
                    }
                }
            }

            // Safety timeout (8s) so transcription never stalls the driving loop
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                task?.cancel()
                finish(nil)
            }
        }
    }

    /// Evaluates spoken sentence against target sentence word-by-word (for Epop Shadowing feedback).
    static func evaluateShadowing(spoken: String, target: String) -> (score: Int, wordResults: [ShadowingWordResult]) {
        let spokenTokens = Set(normalizeTokens(spoken))
        let displayWords = target.split(separator: " ").map(String.init)
        guard !displayWords.isEmpty else { return (0, []) }

        var matchedCount = 0
        var results: [ShadowingWordResult] = []
        for rawWord in displayWords {
            let norm = normalizeSingle(rawWord)
            let hit = norm.isEmpty || spokenTokens.contains(norm) || spokenTokens.contains(where: { closeEnough($0, norm) })
            if hit { matchedCount += 1 }
            results.append(ShadowingWordResult(word: rawWord, matched: hit))
        }
        let score = Int(round(Double(matchedCount) / Double(displayWords.count) * 100))
        return (score, results)
    }

    static func normalizeTokens(_ text: String) -> [String] {
        text
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9' ]", with: " ", options: .regularExpression)
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
    }

    private static func normalizeSingle(_ word: String) -> String {
        word
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9']", with: "", options: .regularExpression)
    }

    private static func closeEnough(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        guard min(a.count, b.count) >= 4 else { return false }
        let aArr = Array(a), bArr = Array(b)
        if abs(aArr.count - bArr.count) > 1 { return false }
        var prev = Array(0...bArr.count)
        var curr = Array(repeating: 0, count: bArr.count + 1)
        for i in 1...aArr.count {
            curr[0] = i
            for j in 1...bArr.count {
                let cost = (aArr[i - 1] == bArr[j - 1]) ? 0 : 1
                curr[j] = min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &curr)
        }
        return prev[bArr.count] <= 1
    }
}
