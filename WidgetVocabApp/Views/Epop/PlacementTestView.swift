import SwiftUI

/// Epop-style 20-question Adaptive Vocabulary Level Placement Test across A1–C2.
/// Dynamically raises or lowers question difficulty based on accuracy, estimates total
/// vocabulary size, and maps to CEFR 10-Level Vocabulary Indicator.
struct PlacementTestView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @Environment(\.dismiss) private var dismiss

    private let tiers = ["a1", "a2", "b1", "b2", "c1", "c2"]
    private let totalQuestions = 20

    @State private var currentStep = 0
    @State private var currentTierIndex = 2 // Start at B1
    @State private var usedWordIds = Set<Int>()
    @State private var currentTarget: VocabWord? = nil
    @State private var currentOptions: [VocabWord] = []
    @State private var tierScoreAccumulator = 0.0
    @State private var correctCount = 0
    @State private var selectedOptionId: Int? = nil
    @State private var isFinished = false

    var body: some View {
        VStack(spacing: 0) {
            if isFinished {
                resultView
            } else if let target = currentTarget {
                questionView(target: target)
            } else {
                ProgressView("準備程度診斷題目…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("20 題英語程度診斷")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if currentTarget == nil {
                loadNextAdaptiveQuestion()
            }
        }
    }

    private func questionView(target: VocabWord) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Text("第 \(currentStep + 1) / \(totalQuestions) 題")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("即時難度：\(tiers[currentTierIndex].uppercased())")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color(hex: "#2563EB"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Color(hex: "#2563EB").opacity(0.14), in: Capsule())
                }

                ProgressView(value: Double(currentStep + 1), total: Double(totalQuestions))
                    .tint(Color(hex: "#2563EB"))

                VStack(spacing: 10) {
                    Text("這個單字的意思是？")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(target.word)
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    if !target.shortPhonetic.isEmpty {
                        Text(target.shortPhonetic)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        speech.speak(target.word, language: "en")
                    } label: {
                        Label("聽發音", systemImage: "speaker.wave.2.fill")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.primary.opacity(0.06), in: Capsule())
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                VStack(spacing: 10) {
                    ForEach(currentOptions) { opt in
                        Button {
                            handleSelection(option: opt, target: target)
                        } label: {
                            HStack {
                                Text(opt.shortMeaning)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                if let sel = selectedOptionId {
                                    if opt.id == target.id {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                    } else if sel == opt.id {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                    }
                                }
                            }
                            .padding(15)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(optionBg(opt: opt, target: target), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedOptionId != nil)
                    }

                    Button {
                        handleDontKnow(target: target)
                    } label: {
                        Text("我不認識這個字（跳過）")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.secondary)
                    }
                    .disabled(selectedOptionId != nil)
                }
            }
            .padding(18)
        }
    }

    private func optionBg(opt: VocabWord, target: VocabWord) -> Color {
        guard let sel = selectedOptionId else {
            return Color(uiColor: .secondarySystemGroupedBackground)
        }
        if opt.id == target.id { return Color.green.opacity(0.15) }
        if sel == opt.id { return Color.red.opacity(0.15) }
        return Color(uiColor: .secondarySystemGroupedBackground)
    }

    private func loadNextAdaptiveQuestion() {
        let deckId = tiers[currentTierIndex]
        let candidates = VocabDatabase.shared.fetchRandomWords(inDeck: deckId, count: 12)
        guard let target = candidates.first(where: { !usedWordIds.contains($0.id) }) ?? candidates.first else {
            finishTest()
            return
        }
        usedWordIds.insert(target.id)
        let distractors = VocabDatabase.shared.fetchRandomWords(inDeck: deckId, count: 3, excludingId: target.id)
        currentTarget = target
        currentOptions = ([target] + distractors).shuffled()
        selectedOptionId = nil
    }

    private func handleSelection(option: VocabWord, target: VocabWord) {
        selectedOptionId = option.id
        let isRight = (option.id == target.id)
        if isRight {
            correctCount += 1
            tierScoreAccumulator += Double(currentTierIndex + 1) * 1.15
            currentTierIndex = min(tiers.count - 1, currentTierIndex + 1)
        } else {
            tierScoreAccumulator += Double(max(0, currentTierIndex)) * 0.35
            currentTierIndex = max(0, currentTierIndex - 1)
        }
        advanceAfterDelay()
    }

    private func handleDontKnow(target: VocabWord) {
        selectedOptionId = -999999
        tierScoreAccumulator += Double(max(0, currentTierIndex)) * 0.2
        currentTierIndex = max(0, currentTierIndex - 1)
        advanceAfterDelay()
    }

    private func advanceAfterDelay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if currentStep + 1 < totalQuestions {
                currentStep += 1
                loadNextAdaptiveQuestion()
            } else {
                finishTest()
            }
        }
    }

    private var computedEstimatedVocab: Int {
        // Map adaptive score to realistic 600...13200 vocabulary estimate
        let maxPossible = Double(totalQuestions) * 6.0 * 1.15
        let ratio = min(1.0, max(0.05, tierScoreAccumulator / maxPossible))
        let est = Int(round((600.0 + ratio * 12400.0) / 50.0) * 50.0)
        return max(600, min(13500, est))
    }

    private var recommendedDeckId: String {
        switch computedEstimatedVocab {
        case ..<1500: return "a1"
        case ..<3000: return "a2"
        case ..<5000: return "b1"
        case ..<7500: return "b2"
        case ..<10500: return "c1"
        default: return "c2"
        }
    }

    private func finishTest() {
        isFinished = true
    }

    private var resultView: some View {
        let est = computedEstimatedVocab
        let level = CEFRVocabLevel.evaluate(estimatedWords: est)
        let recDeck = appState.builtInDecks.first(where: { $0.id == recommendedDeckId })

        return ScrollView {
            VStack(spacing: 18) {
                Text(level.companionEmoji)
                    .font(.system(size: 64))
                    .padding(.top, 12)

                Text("你的詞彙等級：Lv.\(level.levelNumber)（\(level.cefrCode)）")
                    .font(.title2.weight(.bold))

                Text("\(level.title) ・ 預估詞彙量約 \(est.formatted()) 字")
                    .font(.headline)
                    .foregroundStyle(Color(hex: level.accentHex))

                Text(level.canDoDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 10) {
                    Text("個人化學習計畫推薦")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        Image(systemName: recDeck?.icon ?? "book.fill")
                            .font(.title2)
                            .foregroundStyle(recDeck?.accentColor ?? .blue)
                            .frame(width: 44, height: 44)
                            .background((recDeck?.accentColor ?? .blue).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(recDeck?.name ?? "B1 牛津核心")
                                .font(.headline)
                            Text("最符合你目前程度的主力單字本，答對 \(correctCount) / \(totalQuestions) 題")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Button {
                    appState.savePlacementResult(estimatedWords: est, recommendedDeckId: recommendedDeckId)
                    dismiss()
                } label: {
                    Text("套用推薦等級並領取 +100 XP")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color(hex: level.accentHex), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
            .padding(20)
        }
    }
}
