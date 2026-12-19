import AVFoundation
import Foundation
import Speech

enum PronunciationResult: Equatable {
    case idle
    case listening
    case matched(transcript: String)
    case missed(transcript: String)
    case permissionDenied(String)
}

@MainActor
final class PronunciationChecker: ObservableObject {
    @Published var state: PronunciationResult = .idle
    @Published var liveTranscript: String = ""
    @Published var secondsRemaining: Double = 5.0
    @Published var isListening: Bool = false

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var countdownTimer: Timer?
    private var targetWord: VocabWord?

    func startListening(for word: VocabWord) {
        stopListening(evaluate: false)
        targetWord = word
        liveTranscript = ""
        secondsRemaining = 5.0
        state = .listening

        SpeechService.shared.stop()

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor in
                guard let self else { return }
                guard authStatus == .authorized else {
                    self.state = .permissionDenied("請到 iPhone「設定 → 詞瞥」開啟語音辨識權限。")
                    return
                }
                self.requestMicAndBegin(for: word)
            }
        }
    }

    private func requestMicAndBegin(for word: VocabWord) {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.state = .permissionDenied("請到 iPhone「設定 → 詞瞥」開啟麥克風權限。")
                    return
                }
                self.beginSession(for: word)
            }
        }
    }

    private func beginSession(for word: VocabWord) {
        let localeId = word.isJapanese ? "ja-JP" : SharedStore.shared.speechAccent.rawValue
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)),
              recognizer.isAvailable else {
            state = .permissionDenied("此裝置目前無法使用語音辨識（請在實機 iPhone 上使用）。")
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
            state = .listening

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        let spoken = result.bestTranscription.formattedString
                        self.liveTranscript = spoken
                        if self.doesTranscriptMatch(spoken, target: word) {
                            self.stopListening(evaluate: false)
                            self.state = .matched(transcript: spoken)
                            return
                        }
                    }
                    if error != nil && self.isListening {
                        self.stopListening(evaluate: true)
                    }
                }
            }

            let startTime = Date()
            countdownTimer?.invalidate()
            countdownTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    let elapsed = Date().timeIntervalSince(startTime)
                    let left = max(0, 5.0 - elapsed)
                    self.secondsRemaining = left
                    if left <= 0 {
                        self.stopListening(evaluate: true)
                    }
                }
            }
        } catch {
            state = .permissionDenied("無法啟動麥克風：\(error.localizedDescription)")
            stopListening(evaluate: false)
        }
    }

    func stopListening(evaluate: Bool) {
        countdownTimer?.invalidate()
        countdownTimer = nil

        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false

        if evaluate, let target = targetWord {
            let spoken = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
            if doesTranscriptMatch(spoken, target: target) {
                state = .matched(transcript: spoken)
            } else {
                state = .missed(transcript: spoken)
            }
        }
    }

    private func doesTranscriptMatch(_ transcript: String, target: VocabWord) -> Bool {
        let cleanedSpoken = normalize(transcript)
        guard !cleanedSpoken.isEmpty else { return false }

        let targetWordNorm = normalize(target.word)
        let tokens = cleanedSpoken.split(separator: " ").map(String.init)
        if cleanedSpoken == targetWordNorm || tokens.contains(targetWordNorm) {
            return true
        }
        if target.isJapanese {
            let kanaNorm = normalize(target.phonetic)
            if !kanaNorm.isEmpty && (cleanedSpoken.contains(kanaNorm) || cleanedSpoken.contains(targetWordNorm)) {
                return true
            }
        }
        // Tolerate 1-character ASR fuzziness on longer English words
        if targetWordNorm.count >= 6 {
            for token in tokens {
                if levenshteinDistance(token, targetWordNorm) <= 1 {
                    return true
                }
            }
        }
        return false
    }

    private func normalize(_ text: String) -> String {
        text
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9\\u3040-\\u30ff\\u4e00-\\u9fff ]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func levenshteinDistance(_ a: String, _ b: String) -> Int {
        let aChars = Array(a)
        let bChars = Array(b)
        if aChars.isEmpty { return bChars.count }
        if bChars.isEmpty { return aChars.count }
        var prev = Array(0...bChars.count)
        var curr = Array(repeating: 0, count: bChars.count + 1)
        for i in 1...aChars.count {
            curr[0] = i
            for j in 1...bChars.count {
                let cost = (aChars[i - 1] == bChars[j - 1]) ? 0 : 1
                curr[j] = min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &curr)
        }
        return prev[bChars.count]
    }
}
