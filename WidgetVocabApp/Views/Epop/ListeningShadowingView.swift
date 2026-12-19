import SwiftUI

enum ListeningPracticeMode: String, CaseIterable, Identifiable {
    case cloze = "聽寫填空"
    case shadowing = "母語跟讀檢測"

    var id: String { rawValue }
}

/// Epop's Listening Learning + Sentence Shadowing Pronunciation Evaluator.
/// Supports US / UK / AU accents (great for TOEIC), normal & slow speed, linking tips,
/// and word-by-word green/red shadowing accuracy scoring.
struct ListeningShadowingView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @StateObject private var recognizer = SentenceSpeechRecognizer()

    @State private var mode: ListeningPracticeMode = .cloze
    @State private var items: [ListeningItem] = []
    @State private var index = 0

    // Cloze mode state
    @State private var clozeInput = ""
    @State private var clozeChecked = false
    @State private var clozeCorrect = false

    // Shadowing mode state
    @State private var shadowingResults: [ShadowingWordResult] = []
    @State private var shadowingScore: Int? = nil

    private var currentItem: ListeningItem? {
        guard index < items.count else { return nil }
        return items[index]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Mode Picker
                Picker("練習模式", selection: $mode) {
                    ForEach(ListeningPracticeMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)

                // Accent selector (US / UK / AU — TOEIC-ready!)
                HStack(spacing: 8) {
                    ForEach(SpeechAccent.allCases) { accent in
                        Button {
                            appState.updateSpeechSettings(accent: accent)
                            if let item = currentItem {
                                speech.speak(item.sentenceEn, language: "en", slow: false)
                            }
                        } label: {
                            Text(accent.label)
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    appState.speechAccent == accent
                                        ? Color(hex: "#0284C7")
                                        : Color(uiColor: .secondarySystemGroupedBackground),
                                    in: Capsule()
                                )
                                .foregroundStyle(appState.speechAccent == accent ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let item = currentItem {
                    // Audio Player Card
                    VStack(spacing: 14) {
                        HStack {
                            Text("\(item.cefr) ・ \(item.topic)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#0284C7"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 3)
                                .background(Color(hex: "#0284C7").opacity(0.14), in: Capsule())
                            Spacer()
                            Text("第 \(index + 1) / \(items.count) 句")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 12) {
                            Button {
                                speech.speak(item.sentenceEn, language: "en", slow: false)
                            } label: {
                                Label("母語正常語速", systemImage: "play.circle.fill")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color(hex: "#0284C7"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.white)
                            }

                            Button {
                                speech.speak(item.sentenceEn, language: "en", slow: true)
                            } label: {
                                Label("0.75x 慢速", systemImage: "tortoise.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.primary)
                            }
                        }

                        if mode == .cloze {
                            Text(clozeChecked ? item.sentenceEn : maskedSentence(for: item))
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(item.translationZh)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            // Shadowing displays full sentence (or word-by-word green/red highlights once evaluated!)
                            if !shadowingResults.isEmpty {
                                WrapFlowLayout(spacing: 6, rowSpacing: 6) {
                                    ForEach(shadowingResults) { res in
                                        Text(res.word)
                                            .font(.title3.weight(.semibold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(
                                                (res.matched ? Color.green : Color.red).opacity(0.16),
                                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            )
                                            .foregroundStyle(res.matched ? .green : .red)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                Text(item.sentenceEn)
                                    .font(.title3.weight(.semibold))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Text(item.translationZh)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(18)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    if mode == .cloze {
                        clozeInteraction(for: item)
                    } else {
                        shadowingInteraction(for: item)
                    }

                    // Linking & Accent Tip Card (always shown after checking or in shadowing mode)
                    if clozeChecked || mode == .shadowing {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("聽力連音與發音重點", systemImage: "ear.and.waveform")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#0284C7"))
                            Text(item.accentTipZh)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: "#0284C7").opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        nextSentence()
                    } label: {
                        Text("換下一句練習")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(hex: "#0284C7"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("聽力與跟讀訓練")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if items.isEmpty {
                items = EpopCurriculum.listeningItems.shuffled()
            }
            if let first = currentItem {
                speech.speak(first.sentenceEn, language: "en", slow: false)
            }
        }
        .onDisappear {
            recognizer.stop()
            speech.stop()
        }
        .onChange(of: mode) { _, _ in
            resetCurrentState()
        }
    }

    private func clozeInteraction(for item: ListeningItem) -> some View {
        VStack(spacing: 12) {
            TextField("聽音輸入空格的關鍵單字…", text: $clozeInput)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.title3.weight(.semibold))
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .disabled(clozeChecked)
                .onSubmit {
                    checkCloze(for: item)
                }

            if !clozeChecked {
                Button {
                    checkCloze(for: item)
                } label: {
                    Text("檢查聽寫")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color(hex: "#0284C7"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
                .disabled(clozeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: clozeCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(clozeCorrect ? .green : .red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(clozeCorrect ? "聽力超準！+20 XP" : "正確單字：\(item.clozeWord)")
                            .font(.subheadline.weight(.bold))
                        if !clozeCorrect {
                            Text("已自動加入錯題筆記本")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
                .padding(14)
                .background((clozeCorrect ? Color.green : Color.red).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func shadowingInteraction(for item: ListeningItem) -> some View {
        VStack(spacing: 12) {
            Button {
                if recognizer.isListening {
                    recognizer.stop()
                    evaluateShadowing(for: item)
                } else {
                    shadowingResults = []
                    shadowingScore = nil
                    recognizer.start(language: "en")
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: recognizer.isListening ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.title2)
                    Text(recognizer.isListening ? "唸完了，點我評分" : "按一下開始跟讀整句")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(recognizer.isListening ? Color.red : Color(hex: "#0F766E"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .foregroundStyle(.white)
            }

            if recognizer.isListening && !recognizer.transcript.isEmpty {
                Text("即時辨識：\(recognizer.transcript)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let err = recognizer.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            if let score = shadowingScore {
                HStack(spacing: 12) {
                    Text("\(score)%")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(score >= 80 ? .green : (score >= 60 ? .orange : .red))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(score >= 80 ? "發音與流暢度極佳！+25 XP" : (score >= 60 ? "很不錯！注意紅色標記的單字發音" : "再聽一次慢速示範並挑戰一次！"))
                            .font(.subheadline.weight(.bold))
                        Text("辨識結果：\(recognizer.transcript.isEmpty ? "（未偵測到語音）" : recognizer.transcript)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func maskedSentence(for item: ListeningItem) -> String {
        let escaped = NSRegularExpression.escapedPattern(for: item.clozeWord)
        guard let regex = try? NSRegularExpression(pattern: "\\b\(escaped)\\b", options: [.caseInsensitive]) else {
            return item.sentenceEn
        }
        let range = NSRange(item.sentenceEn.startIndex..<item.sentenceEn.endIndex, in: item.sentenceEn)
        return regex.stringByReplacingMatches(in: item.sentenceEn, options: [], range: range, withTemplate: "______")
    }

    private func checkCloze(for item: ListeningItem) {
        clozeChecked = true
        let cleaned = clozeInput.trimmingCharacters(in: CharacterSet.alphanumerics.inverted).lowercased()
        clozeCorrect = (cleaned == item.clozeWord.lowercased())
        if clozeCorrect {
            appState.awardXP(20, skill: .listening)
        } else {
            appState.recordMistake(
                id: "listen_\(item.id)",
                category: .listening,
                prompt: maskedSentence(for: item),
                promptZh: item.translationZh,
                correctAnswer: item.clozeWord,
                wrongAnswer: clozeInput,
                explanationZh: "完整句子：\(item.sentenceEn)\n連音提示：\(item.accentTipZh)"
            )
        }
        speech.speak(item.sentenceEn, language: "en", slow: false)
    }

    private func evaluateShadowing(for item: ListeningItem) {
        let eval = SentenceSpeechRecognizer.evaluateShadowing(spoken: recognizer.transcript, target: item.sentenceEn)
        shadowingScore = eval.score
        shadowingResults = eval.wordResults
        if eval.score >= 70 {
            appState.awardXP(25, skill: .speaking)
        }
    }

    private func nextSentence() {
        resetCurrentState()
        if index + 1 < items.count {
            index += 1
        } else {
            items.shuffle()
            index = 0
        }
        if let next = currentItem {
            speech.speak(next.sentenceEn, language: "en", slow: false)
        }
    }

    private func resetCurrentState() {
        recognizer.stop()
        clozeInput = ""
        clozeChecked = false
        clozeCorrect = false
        shadowingResults = []
        shadowingScore = nil
    }
}
