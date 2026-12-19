import SwiftUI

struct QuizQuestion: Identifiable {
    let id = UUID()
    let target: VocabWord
    let options: [VocabWord]
}

struct QuizView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @Environment(\.dismiss) private var dismiss

    let mode: QuizMode

    @State private var questions: [QuizQuestion] = []
    @State private var currentIndex = 0
    @State private var selectedOptionId: Int? = nil
    @State private var spellingInput = ""
    @State private var spellingSubmitted = false
    @State private var correctCount = 0
    @State private var missedWords: [VocabWord] = []
    @State private var isFinished = false

    private var currentQuestion: QuizQuestion? {
        guard currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            if isFinished {
                resultView
            } else if let question = currentQuestion {
                quizContent(for: question)
            } else {
                ProgressView("載入測驗中…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(mode.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if questions.isEmpty {
                startNewRound()
            }
        }
    }

    private func startNewRound() {
        let targets = appState.quizWords(forDeck: appState.activeDeckId, count: 10)
        questions = targets.map { target in
            let distractors = appState.distractorWords(for: target, count: 3)
            let opts = ([target] + distractors).shuffled()
            return QuizQuestion(target: target, options: opts)
        }
        currentIndex = 0
        selectedOptionId = nil
        spellingInput = ""
        spellingSubmitted = false
        correctCount = 0
        missedWords = []
        isFinished = false

        if mode == .spelling, let first = questions.first {
            speech.speak(first.target.word, language: first.target.language)
        }
    }

    private func quizContent(for question: QuizQuestion) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                // Progress bar
                HStack {
                    Text("第 \(currentIndex + 1) / \(questions.count) 題")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("答對 \(correctCount)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }

                ProgressView(value: Double(currentIndex + 1), total: Double(max(1, questions.count)))
                    .tint(mode.tint)

                // Prompt card
                VStack(spacing: 10) {
                    switch mode {
                    case .wordToMeaning:
                        Text(question.target.word)
                            .font(.system(size: 36, weight: .bold, design: .serif))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        if !question.target.displayPhonetic.isEmpty {
                            Text(question.target.displayPhonetic)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Button {
                            speech.speak(question.target.word, language: question.target.language)
                        } label: {
                            Label("朗讀發音", systemImage: "speaker.wave.2.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(mode.tint.opacity(0.14), in: Capsule())
                                .foregroundStyle(mode.tint)
                        }
                        .padding(.top, 2)

                    case .meaningToWord:
                        Text(question.target.shortMeaning)
                            .font(.title2.weight(.bold))
                            .multilineTextAlignment(.center)
                        if !question.target.pos.isEmpty {
                            Text(question.target.pos)
                                .font(.caption.italic())
                                .foregroundStyle(.secondary)
                        }

                    case .spelling:
                        Button {
                            speech.speak(question.target.word, language: question.target.language)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: "speaker.wave.3.fill")
                                    .font(.system(size: 34))
                                    .foregroundStyle(mode.tint)
                                Text("點一下重播發音")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 8)
                        }

                        Text(question.target.shortMeaning)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)

                        if !question.target.displayPhonetic.isEmpty {
                            Text(question.target.displayPhonetic)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                // Answer UI
                if mode == .spelling {
                    spellingAnswerSection(for: question)
                } else {
                    multipleChoiceSection(for: question)
                }

                // Next button once answered
                if selectedOptionId != nil || spellingSubmitted {
                    Button {
                        advanceQuestion()
                    } label: {
                        Text(currentIndex + 1 < questions.count ? "下一題" : "查看成績")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(mode.tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(18)
        }
    }

    private func multipleChoiceSection(for question: QuizQuestion) -> some View {
        VStack(spacing: 10) {
            ForEach(question.options) { option in
                let isSelected = selectedOptionId == option.id
                let isCorrect = option.id == question.target.id
                let hasAnswered = selectedOptionId != nil

                Button {
                    guard !hasAnswered else { return }
                    selectedOptionId = option.id
                    appState.recordQuizResult(correct: isCorrect)
                    if isCorrect {
                        correctCount += 1
                        appState.awardXP(10, skill: .vocab, countAsStudyActivity: false)
                    } else {
                        missedWords.append(question.target)
                        appState.reviewWord(question.target, rating: .again)
                        appState.recordMistake(
                            id: "quiz_\(question.target.id)",
                            category: .quiz,
                            prompt: "\(question.target.word) \(question.target.shortPhonetic)",
                            promptZh: question.target.exampleZh,
                            correctAnswer: question.target.shortMeaning,
                            wrongAnswer: mode == .wordToMeaning ? option.shortMeaning : option.word,
                            explanationZh: question.target.fullMeaning + (question.target.exampleEn.isEmpty ? "" : "\n例句：\(question.target.exampleEn)"),
                            wordId: question.target.id
                        )
                    }
                    speech.speak(question.target.word, language: question.target.language)
                } label: {
                    HStack {
                        Text(mode == .wordToMeaning ? option.shortMeaning : option.word)
                            .font(mode == .wordToMeaning ? .subheadline.weight(.medium) : .title3.weight(.semibold))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if hasAnswered {
                            if isCorrect {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            } else if isSelected {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(optionBackground(isSelected: isSelected, isCorrect: isCorrect, hasAnswered: hasAnswered),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(optionBorder(isSelected: isSelected, isCorrect: isCorrect, hasAnswered: hasAnswered), lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func spellingAnswerSection(for question: QuizQuestion) -> some View {
        let isCorrect = spellingInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            == question.target.word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return VStack(spacing: 12) {
            TextField("請輸入單字拼法…", text: $spellingInput)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.title3.weight(.semibold))
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .disabled(spellingSubmitted)
                .onSubmit {
                    submitSpelling(for: question)
                }

            if !spellingSubmitted {
                Button {
                    submitSpelling(for: question)
                } label: {
                    Text("送出答案")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(mode.tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .disabled(spellingInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(isCorrect ? .green : .red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isCorrect ? "拼寫完全正確！" : "正確拼法：\(question.target.word)")
                            .font(.subheadline.weight(.bold))
                        if !isCorrect {
                            Text("已自動排入今日複習清單")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
                .padding(14)
                .background((isCorrect ? Color.green : Color.red).opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func submitSpelling(for question: QuizQuestion) {
        guard !spellingSubmitted else { return }
        spellingSubmitted = true
        let matched = spellingInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            == question.target.word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        appState.recordQuizResult(correct: matched)
        if matched {
            correctCount += 1
        } else {
            missedWords.append(question.target)
            appState.reviewWord(question.target, rating: .again)
        }
        speech.speak(question.target.word, language: question.target.language)
    }

    private func advanceQuestion() {
        if currentIndex + 1 < questions.count {
            currentIndex += 1
            selectedOptionId = nil
            spellingInput = ""
            spellingSubmitted = false
            if mode == .spelling, let next = currentQuestion {
                speech.speak(next.target.word, language: next.target.language)
            }
        } else {
            isFinished = true
        }
    }

    private func optionBackground(isSelected: Bool, isCorrect: Bool, hasAnswered: Bool) -> Color {
        guard hasAnswered else { return Color(uiColor: .secondarySystemGroupedBackground) }
        if isCorrect { return Color.green.opacity(0.14) }
        if isSelected { return Color.red.opacity(0.14) }
        return Color(uiColor: .secondarySystemGroupedBackground)
    }

    private func optionBorder(isSelected: Bool, isCorrect: Bool, hasAnswered: Bool) -> Color {
        guard hasAnswered else { return Color.clear }
        if isCorrect { return .green }
        if isSelected { return .red }
        return .clear
    }

    private var resultView: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: correctCount >= 8 ? "trophy.fill" : "star.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.orange)
                    .padding(.top, 18)

                Text("本輪得分 \(correctCount) / \(questions.count)")
                    .font(.title.weight(.bold))

                Text(correctCount >= 8 ? "表現超棒！這些單字已經牢牢記住了。" : "答錯的單字已自動排回今日複習清單。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if !missedWords.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("本輪待加強單字")
                            .font(.subheadline.weight(.bold))
                        ForEach(missedWords) { w in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(w.word)
                                        .font(.headline)
                                    Text(w.shortMeaning)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    speech.speak(w.word, language: w.language)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .foregroundStyle(mode.tint)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                HStack(spacing: 12) {
                    Button {
                        startNewRound()
                    } label: {
                        Text("再測一輪")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(mode.tint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
            }
            .padding(20)
        }
    }
}
