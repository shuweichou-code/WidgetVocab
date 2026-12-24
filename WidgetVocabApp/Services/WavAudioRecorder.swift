import AVFoundation
import AudioToolbox
import Foundation

/// Records 16kHz 16-bit Mono PCM `.wav` directly for Gemini multimodal audio input,
/// with car-Bluetooth / AirPods routing and optional VAD (automatic silence detection)
/// for eyes-free driving mode.
@MainActor
final class WavAudioRecorder: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var audioLevel: Float = 0.0 // Normalized 0.0 ... 1.0
    @Published var recordingSeconds: Double = 0.0
    @Published var errorMessage: String? = nil

    private var recorder: AVAudioRecorder?
    private var meterTimer: Timer?
    private var fileURL: URL?
    private var startedAt: Date?
    private var hasDetectedSpeech = false
    private var lastSpeechAt: Date?
    private var autoStopEnabled = false
    private var onAutoComplete: ((Data?) -> Void)?

    // Adaptive VAD tuning for car cabin road/engine noise vs. human voice
    private let baseSpeechThresholdDB: Float = -35.0
    private let baseSilenceThresholdDB: Float = -42.0
    private let silenceHoldSeconds: TimeInterval = 1.6
    private let maxNoSpeechTimeout: TimeInterval = 10.0
    private let maxRecordingDuration: TimeInterval = 22.0

    private var calibrationSamples: [Float] = []
    private var dynamicSpeechThresholdDB: Float = -35.0
    private var dynamicSilenceThresholdDB: Float = -42.0

    func startRecording(
        autoStopOnSilence: Bool = false,
        playCueBeep: Bool = true,
        onAutoComplete: ((Data?) -> Void)? = nil
    ) {
        stopRecording(deliverAutoCallback: false)
        errorMessage = nil
        SpeechService.shared.stop()

        self.autoStopEnabled = autoStopOnSilence
        self.onAutoComplete = onAutoComplete

        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.errorMessage = "請至 iPhone「設定 → WidgetVocab」開啟麥克風權限。"
                    let cb = self.onAutoComplete
                    self.onAutoComplete = nil
                    cb?(nil)
                    return
                }
                self.beginCapture(playCueBeep: playCueBeep)
            }
        }
    }

    private func beginCapture(playCueBeep: Bool) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
            )
            try session.setActive(true)

            if playCueBeep {
                AudioServicesPlaySystemSound(1113) // Soft start-recording cue
            }

            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("plan_a_\(UUID().uuidString).wav")
            self.fileURL = tempURL

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatLinearPCM),
                AVSampleRateKey: 16_000.0,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let rec = try AVAudioRecorder(url: tempURL, settings: settings)
            rec.isMeteringEnabled = true
            rec.prepareToRecord()
            guard rec.record() else {
                errorMessage = "無法啟動麥克風錄音。"
                let cb = onAutoComplete
                onAutoComplete = nil
                cb?(nil)
                return
            }

            self.recorder = rec
            self.isRecording = true
            self.startedAt = Date()
            self.hasDetectedSpeech = false
            self.lastSpeechAt = nil
            self.recordingSeconds = 0
            self.audioLevel = 0
            self.calibrationSamples = []
            self.dynamicSpeechThresholdDB = baseSpeechThresholdDB
            self.dynamicSilenceThresholdDB = baseSilenceThresholdDB

            meterTimer?.invalidate()
            meterTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.tickMeters()
                }
            }
        } catch {
            errorMessage = "麥克風啟動失敗：\(error.localizedDescription)"
            let cb = onAutoComplete
            onAutoComplete = nil
            cb?(nil)
        }
    }

    private func tickMeters() {
        guard let recorder, isRecording, let startedAt else { return }
        recorder.updateMeters()
        let power = recorder.averagePower(forChannel: 0) // -160 ... 0 dB
        let normalized = max(0, min(1, (power + 55.0) / 50.0))
        audioLevel = normalized

        let now = Date()
        let elapsed = now.timeIntervalSince(startedAt)
        recordingSeconds = elapsed

        // Calibrate cabin ambient noise floor during the first 0.35s (skip the cue beep spike)
        if elapsed >= 0.15 && elapsed <= 0.45 && calibrationSamples.count < 3 {
            calibrationSamples.append(power)
            let ambient = calibrationSamples.reduce(0, +) / Float(calibrationSamples.count)
            dynamicSpeechThresholdDB = min(-16.0, max(baseSpeechThresholdDB, ambient + 8.5))
            dynamicSilenceThresholdDB = min(-20.0, max(baseSilenceThresholdDB, ambient + 4.0))
        }

        if elapsed >= 0.25 {
            if power > dynamicSpeechThresholdDB {
                hasDetectedSpeech = true
                lastSpeechAt = now
            } else if power > dynamicSilenceThresholdDB && hasDetectedSpeech {
                lastSpeechAt = now
            }
        }

        if autoStopEnabled {
            if elapsed >= maxRecordingDuration {
                finishAndDeliver()
                return
            }
            if hasDetectedSpeech, let lastSpeechAt, now.timeIntervalSince(lastSpeechAt) >= silenceHoldSeconds {
                finishAndDeliver()
                return
            }
            if !hasDetectedSpeech && elapsed >= maxNoSpeechTimeout {
                let cb = onAutoComplete
                onAutoComplete = nil
                _ = stopAndFetchWavData()
                cb?(nil)
                return
            }
        }
    }

    @discardableResult
    func stopAndFetchWavData() -> Data? {
        guard isRecording else { return nil }
        meterTimer?.invalidate()
        meterTimer = nil
        recorder?.stop()
        recorder = nil
        isRecording = false
        audioLevel = 0

        guard let fileURL else { return nil }
        let data = try? Data(contentsOf: fileURL)
        try? FileManager.default.removeItem(at: fileURL)
        self.fileURL = nil
        return data
    }

    func stopRecording(deliverAutoCallback: Bool = false) {
        let cb = onAutoComplete
        onAutoComplete = nil
        let data = stopAndFetchWavData()
        // Always resolve the callback (passing nil on cancel) so async continuations never leak!
        if deliverAutoCallback {
            cb?(data)
        } else {
            cb?(nil)
        }
    }

    private func finishAndDeliver() {
        AudioServicesPlaySystemSound(1114) // Soft stop-recording cue
        let cb = onAutoComplete
        onAutoComplete = nil
        let data = stopAndFetchWavData()
        cb?(data)
    }

    static func playSuccessChime() {
        AudioServicesPlaySystemSound(1025)
    }

    static func playStageChime() {
        AudioServicesPlaySystemSound(1022)
    }
}
