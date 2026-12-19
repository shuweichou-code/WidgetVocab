import SwiftUI

/// 5-second countdown pronunciation drill matching Widget Vocabulary's signature speaking mode.
struct PronunciationView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var checker = PronunciationChecker()
    @ObservedObject private var speech = SpeechService.shared

    @State private var queue: [VocabWord] = []
    @State private var index = 0
    @State private var hasRecordedOutcome = false

    private var currentWord: VocabWord? {
        guard index < queue.count else { return nil }
        return queue[index]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Streak banner
                HStack {
                    Label("目前連勝：\(appState.stats.pronunciationStreak)", systemImage: "flame.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.orange)
                    Spacer()
                    Text("最高紀錄：\(appState.stats.pronunciationBestStreak)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                if let word = currentWord {
                    // Target Word Card
                    VStack(spacing: 12) {
                        Text("請在 5 秒內大聲唸出")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(hex: "#B45309"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color(hex: "#B45309").opacity(0.12), in: Capsule())

                        Text(word.word)
                            .font(.system(size: 40, weight: .bold, design: .serif))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)

                        if !word.displayPhonetic.isEmpty {
                            Text(word.displayPhonetic)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }

                        Text(word.shortMeaning)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button {
                            speech.speak(word.word, language: word.language)
                        } label: {
                            Label("聆聽標準發音", systemImage: "speaker.wave.2.fill")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.primary.opacity(0.07), in: Capsule())
                        }
                        .padding(.top, 4)
                    }
                    .padding(26)
                    .frame(maxWidth: .infinity)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    // Countdown ring & Microphone control
                    ZStack {
                        Circle()
                            .stroke(Color.primary.opacity(0.08), lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: checker.isListening ? max(0, checker.secondsRemaining / 5.0) : 1.0)
                            .stroke(ringColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.05), value: checker.secondsRemaining)

                        Button {
                            if checker.isListening {
                                checker.stopListening(evaluate: true)
                            } else {
                                hasRecordedOutcome = false
                                checker.startListening(for: word)
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: checker.isListening ? "stop.fill" : "mic.fill")
                                    .font(.system(size: 30, weight: .semibold))
                                Text(checker.isListening ? String(format: "%.1fs", checker.secondsRemaining) : "開始唸出")
                                    .font(.caption.weight(.bold))
                                    .monospacedDigit()
                            }
                            .frame(width: 104, height: 104)
                            .background(ringColor.opacity(0.14), in: Circle())
                            .foregroundStyle(ringColor)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: 132, height: 132)
                    .padding(.vertical, 6)

                    // Live transcript & feedback
                    feedbackBanner(for: word)

                    // Next word button
                    Button {
                        nextWord()
                    } label: {
                        Text("換下一個單字")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(hex: "#B45309"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("開口發音練習")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if queue.isEmpty {
                queue = appState.quizWords(forDeck: appState.activeDeckId, count: 20)
            }
        }
        .onDisappear {
            checker.stopListening(evaluate: false)
        }
        .onChange(of: checker.state) { _, newState in
            guard let word = currentWord, !hasRecordedOutcome else { return }
            switch newState {
            case .matched:
                hasRecordedOutcome = true
                appState.recordPronunciationResult(word: word, matched: true)
                speech.speak(word.word, language: word.language)
            case .missed:
                hasRecordedOutcome = true
                appState.recordPronunciationResult(word: word, matched: false)
            default:
                break
            }
        }
    }

    private var ringColor: Color {
        switch checker.state {
        case .matched: return .green
        case .missed: return .red
        case .listening: return Color(hex: "#B45309")
        default: return Color(hex: "#B45309")
        }
    }

    @ViewBuilder
    private func feedbackBanner(for word: VocabWord) -> some View {
        switch checker.state {
        case .idle:
            Text("按下麥克風並大聲唸出「\(word.word)」")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .listening:
            VStack(spacing: 4) {
                Text("正在聆聽…")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(hex: "#B45309"))
                if !checker.liveTranscript.isEmpty {
                    Text("辨識中：\(checker.liveTranscript)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        case .matched(let transcript):
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("發音正確！連勝 +1")
                        .font(.subheadline.weight(.bold))
                    Text("辨識結果：\(transcript)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(14)
            .background(Color.green.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        case .missed(let transcript):
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("再試一次看看！")
                        .font(.subheadline.weight(.bold))
                    Text(transcript.isEmpty ? "沒有偵測到聲音，請靠近麥克風再試。" : "聽到的是「\(transcript)」，可以先聽標準發音再唸。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(14)
            .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        case .permissionDenied(let message):
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .padding(12)
                .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func nextWord() {
        checker.stopListening(evaluate: false)
        checker.state = .idle
        checker.liveTranscript = ""
        hasRecordedOutcome = false
        if index + 1 < queue.count {
            index += 1
        } else {
            queue = appState.quizWords(forDeck: appState.activeDeckId, count: 20)
            index = 0
        }
    }
}
