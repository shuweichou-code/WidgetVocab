import SwiftUI

struct ClozeQuestion: Identifiable {
    let id = UUID()
    let word: VocabWord
    let maskedSentence: String
    let targetMatch: String
}

/// Epop's signature Context Fill-in-the-Blank drill with progressive letter hints,
/// voice typing (speak the missing word), combo XP, and automatic Mistake Notebook logging.
struct ContextClozeView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @StateObject private var voiceInput = SentenceSpeechRecognizer()
    @Environment(\.dismiss) private var dismiss

    @State private var questions: [ClozeQuestion] = []
    @State private var currentIndex = 0
    @State private var answerInput = ""
    @State private var hintStage = 0 // 0=none, 1=first/last, 2=more letters + IPA, 3=audio
    @State private var submitted = false
    @State private var wasCorrect = false
    @State private var combo = 0
    @State private var score = 0
    @State private var isFinished = false

    private var currentQuestion: ClozeQuestion? {
        guard currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            if isFinished {
                finishedView
            } else if let q = currentQuestion {
                questionContent(for: q)
            } else {
                ProgressView("載入語境填空題…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("語境填空挑戰")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if questions.isEmpty {
                loadQuestions()
            }
        }
        .onDisappear {
            voiceInput.stop()
        }
        .onChange(of: voiceInput.transcript) { _, newValue in
            guard !submitted, !newValue.isEmpty else { return }
            answerInput = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let q = currentQuestion, checkMatch(answerInput, expected: q.targetMatch) {
                voiceInput.stop()
                submitAnswer(for: q)
            }
        }
    }

    private func loadQuestions() {
        // Pull rich bilingual example sentences (preferring phrases + all enriched words)
        let pool = VocabDatabase.shared.fetchWordsWithExamples(deckId: nil, limit: 60)
        var built: [ClozeQuestion] = []
        for w in pool.shuffled() {
            if let masked = makeMaskedSentence(sentence: w.exampleEn, target: w.word) {
                built.append(ClozeQuestion(word: w, maskedSentence: masked.masked, targetMatch: masked.matchedForm))
            }
            if built.count >= 10 { break }
        }
        questions = built
        currentIndex = 0
        resetTurn()
        combo = 0
        score = 0
        isFinished = false
    }

    private func makeMaskedSentence(sentence: String, target: String) -> (masked: String, matchedForm: String)? {
        let escaped = NSRegularExpression.escapedPattern(for: target)
        // Match exact word/phrase or simple inflected form (e.g., negotiating / practiced / priorities)
        let stem = target.count >= 5 && target.hasSuffix("e") ? String(target.dropLast()) : target
        let escapedStem = NSRegularExpression.escapedPattern(for: stem)
        let pattern = target.contains(" ")
            ? "\\b\(escaped)\\b"
            : "\\b(?:\(escaped)|\(escapedStem)(?:s|es|ed|d|ing|er|est|ly)?)\\b"

        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
        guard let match = regex.firstMatch(in: sentence, options: [], range: range),
              let swiftRange = Range(match.range, in: sentence) else {
            return nil
        }
        let matchedForm = String(sentence[swiftRange])
        let masked = sentence.replacingCharacters(in: swiftRange, with: "________")
        return (masked, matchedForm)
    }

    private func questionContent(for q: ClozeQuestion) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header strip: progress + combo badge
                HStack {
                    Text("第 \(currentIndex + 1) / \(questions.count) 題")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if combo >= 2 {
                        Label("連擊 x\(combo)", systemImage: "flame.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.14), in: Capsule())
                    }
                    Text("答對 \(score)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }

                ProgressView(value: Double(currentIndex + 1), total: Double(max(1, questions.count)))
                    .tint(Color(hex: "#EA580C"))

                // Sentence Prompt Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(q.word.pos.isEmpty ? "實戰語境" : q.word.pos)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color(hex: "#EA580C"))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Color(hex: "#EA580C").opacity(0.14), in: Capsule())

                        Text("提示：\(q.word.shortMeaning)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Spacer()
                    }

                    Text(submitted ? q.word.exampleEn : q.maskedSentence)
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    if !q.word.exampleZh.isEmpty {
                        Text(q.word.exampleZh)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if hintStage > 0 && !submitted {
                        HStack(spacing: 8) {
                            Image(systemName: "lightbulb.fill")
                                .foregroundStyle(.yellow)
                            Text(hintMask(for: q.targetMatch, stage: hintStage))
                                .font(.system(.subheadline, design: .monospaced).weight(.bold))
                                .foregroundStyle(Color(hex: "#EA580C"))
                            if hintStage >= 2 && !q.word.shortPhonetic.isEmpty {
                                Text(q.word.shortPhonetic)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                // Keyboard + Voice Typing Input Row (Epop's beloved hybrid input)
                HStack(spacing: 10) {
                    TextField("輸入或用語音唸出空格單字…", text: $answerInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.title3.weight(.semibold))
                        .padding(14)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .disabled(submitted)
                        .onSubmit {
                            submitAnswer(for: q)
                        }

                    Button {
                        if voiceInput.isListening {
                            voiceInput.stop()
                        } else {
                            voiceInput.start(language: "en")
                        }
                    } label: {
                        Image(systemName: voiceInput.isListening ? "stop.circle.fill" : "mic.fill")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(voiceInput.isListening ? Color.red : Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(submitted)
                }

                if voiceInput.isListening {
                    Text("正在聽你說… 直接唸出空格單字即可自動填入！")
                        .font(.caption)
                        .foregroundStyle(Color(hex: "#EA580C"))
                } else if let err = voiceInput.errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                // Action buttons before submission
                if !submitted {
                    HStack(spacing: 10) {
                        Button {
                            revealNextHint(for: q)
                        } label: {
                            Label(hintButtonTitle, systemImage: "lightbulb")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            submitAnswer(for: q)
                        } label: {
                            Text("送出答案")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .disabled(answerInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    Button("想不起來，直接看解析") {
                        submitAnswer(for: q, gaveUp: true)
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                } else {
                    // Instant Feedback & Explanation Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: wasCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(wasCorrect ? .green : .red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(wasCorrect ? "答對了！+20 XP" : "正確答案：\(q.targetMatch)")
                                    .font(.headline)
                                Text(wasCorrect ? "語感超棒！" : "已自動收錄到「錯題筆記本」方便之後專攻複習")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                speech.speak(q.word.exampleEn, language: "en")
                            } label: {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color(hex: "#EA580C"))
                            }
                        }

                        Divider()

                        Text("\(q.word.word) \(q.word.shortPhonetic) — \(q.word.fullMeaning)")
                            .font(.subheadline.weight(.medium))

                        if !q.word.synonymList.isEmpty {
                            Text("同義／相關表達：\(q.word.synonymList.joined(separator: " ・ "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((wasCorrect ? Color.green : Color.red).opacity(0.11), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button {
                        nextQuestion()
                    } label: {
                        Text(currentIndex + 1 < questions.count ? "下一題" : "完成本輪挑戰")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(18)
        }
    }

    private var hintButtonTitle: String {
        switch hintStage {
        case 0: return "字首提示"
        case 1: return "更多字母"
        default: return "聽發音提示"
        }
    }

    private func revealNextHint(for q: ClozeQuestion) {
        hintStage = min(3, hintStage + 1)
        if hintStage >= 3 {
            speech.speak(q.targetMatch, language: "en", slow: true)
        }
    }

    private func hintMask(for target: String, stage: Int) -> String {
        let chars = Array(target)
        return chars.enumerated().map { idx, ch in
            if ch == " " || ch == "-" || ch == "'" { return String(ch) }
            if stage == 1 {
                return (idx == 0 || idx == chars.count - 1) ? String(ch) : "_"
            } else {
                return (idx == 0 || idx == chars.count - 1 || idx % 2 == 0) ? String(ch) : "_"
            }
        }.joined(separator: " ")
    }

    private func checkMatch(_ input: String, expected: String) -> Bool {
        let a = input.lowercased().trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        let b = expected.lowercased().trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard !a.isEmpty else { return false }
        if a == b { return true }
        // Voice typing sometimes transcribes the whole sentence containing the target
        let tokens = a.split(separator: " ").map(String.init)
        return tokens.contains(b) || a.contains(b)
    }

    private func submitAnswer(for q: ClozeQuestion, gaveUp: Bool = false) {
        guard !submitted else { return }
        voiceInput.stop()
        submitted = true
        let ok = !gaveUp && (checkMatch(answerInput, expected: q.targetMatch) || checkMatch(answerInput, expected: q.word.word))
        wasCorrect = ok
        if ok {
            score += 1
            combo += 1
            appState.awardXP(20, skill: .vocab)
        } else {
            combo = 0
            appState.recordMistake(
                id: "cloze_\(q.word.id)",
                category: .vocabCloze,
                prompt: q.maskedSentence,
                promptZh: q.word.exampleZh,
                correctAnswer: q.targetMatch,
                wrongAnswer: gaveUp ? "（查看解析）" : answerInput,
                explanationZh: "\(q.word.word) \(q.word.shortPhonetic)：\(q.word.fullMeaning)\n完整例句：\(q.word.exampleEn)",
                wordId: q.word.id
            )
            appState.reviewWord(q.word, rating: .again)
        }
        speech.speak(q.word.exampleEn, language: "en")
    }

    private func nextQuestion() {
        if currentIndex + 1 < questions.count {
            currentIndex += 1
            resetTurn()
        } else {
            isFinished = true
        }
    }

    private func resetTurn() {
        answerInput = ""
        hintStage = 0
        submitted = false
        wasCorrect = false
        voiceInput.stop()
        voiceInput.transcript = ""
    }

    private var finishedView: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundStyle(Color(hex: "#EA580C"))
            Text("語境填空完成！")
                .font(.title.weight(.bold))
            Text("本輪答對 \(score) / \(questions.count) 題，獲得 +\(score * 20) XP")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button {
                    loadQuestions()
                } label: {
                    Text("再挑戰一輪")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                Button {
                    dismiss()
                } label: {
                    Text("返回")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }
}
