import SwiftUI

struct GrammarTile: Identifiable, Hashable {
    let id = UUID()
    let text: String
}

/// Native iOS 16+ wrapping flow layout for interactive grammar word chips & dialogue tokens.
struct WrapFlowLayout: Layout {
    var spacing: CGFloat = 8
    var rowSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += rowHeight + rowSpacing
                rowHeight = 0
            }
            usedWidth = max(usedWidth, currentX + size.width)
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxWidth, usedWidth), height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += rowHeight + rowSpacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Epop's signature Grammar Card Arrangement game (排列單字卡片學文法 + 詳盡中文解析).
struct GrammarBuilderView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared

    @State private var selectedCategory = "全部題型"
    @State private var challenges: [GrammarChallenge] = []
    @State private var currentIndex = 0
    @State private var placedTiles: [GrammarTile] = []
    @State private var bankTiles: [GrammarTile] = []
    @State private var checked = false
    @State private var isCorrect = false
    @State private var correctCount = 0
    @State private var aiChallengeTarget: GrammarChallenge? = nil

    private var currentChallenge: GrammarChallenge? {
        guard currentIndex < challenges.count else { return nil }
        return challenges[currentIndex]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Category Filter Bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(EpopCurriculum.grammarCategories, id: \.self) { cat in
                            Button {
                                selectedCategory = cat
                                loadChallenges()
                            } label: {
                                Text(cat)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        selectedCategory == cat
                                            ? Color(hex: "#7C3AED")
                                            : Color(uiColor: .secondarySystemGroupedBackground),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(selectedCategory == cat ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let item = currentChallenge {
                    // Progress header
                    HStack {
                        Text("第 \(currentIndex + 1) / \(challenges.count) 題")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(item.cefr) ・ \(item.category)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color(hex: "#7C3AED"))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Color(hex: "#7C3AED").opacity(0.14), in: Capsule())
                    }

                    // Chinese Prompt Card
                    VStack(alignment: .leading, spacing: 8) {
                        Text("請排列下方單字卡組成正確英文句子（含 1–2 個干擾詞）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(item.promptZh)
                            .font(.title3.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    // Answer Drop Zone
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("你的句子")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            if !placedTiles.isEmpty && !checked {
                                Button("清空") {
                                    withAnimation(.spring(duration: 0.25)) {
                                        bankTiles.append(contentsOf: placedTiles)
                                        placedTiles.removeAll()
                                    }
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red)
                            }
                        }

                        if placedTiles.isEmpty {
                            Text("點擊下方字卡依序組句…")
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                                .frame(maxWidth: .infinity, minHeight: 54, alignment: .center)
                        } else {
                            WrapFlowLayout(spacing: 8, rowSpacing: 8) {
                                ForEach(placedTiles) { tile in
                                    Button {
                                        guard !checked else { return }
                                        withAnimation(.spring(duration: 0.22)) {
                                            if let idx = placedTiles.firstIndex(of: tile) {
                                                placedTiles.remove(at: idx)
                                                bankTiles.append(tile)
                                            }
                                        }
                                    } label: {
                                        Text(tile.text)
                                            .font(.subheadline.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Color(hex: "#7C3AED").opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                            .foregroundStyle(Color(hex: "#7C3AED"))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
                        }
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(checked ? (isCorrect ? Color.green : Color.red) : Color.primary.opacity(0.08), lineWidth: checked ? 2 : 1)
                    )

                    // Scrambled Word Bank
                    WrapFlowLayout(spacing: 8, rowSpacing: 8) {
                        ForEach(bankTiles) { tile in
                            Button {
                                guard !checked else { return }
                                withAnimation(.spring(duration: 0.22)) {
                                    if let idx = bankTiles.firstIndex(of: tile) {
                                        bankTiles.remove(at: idx)
                                        placedTiles.append(tile)
                                    }
                                }
                            } label: {
                                Text(tile.text)
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 9)
                                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                                    )
                                    .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)

                    // Action / Result Area
                    if !checked {
                        HStack(spacing: 10) {
                            Button {
                                placeNextHintTile(for: item)
                            } label: {
                                Label("提示一格", systemImage: "lightbulb.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)

                            Button {
                                checkSentence(for: item)
                            } label: {
                                Text("檢查文法")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(Color(hex: "#7C3AED"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(.white)
                            }
                            .disabled(placedTiles.isEmpty)
                        }
                    } else {
                        // Detailed Epop-Style Grammar Explanation Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: isCorrect ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(isCorrect ? .green : .red)
                                Text(isCorrect ? "文法完全正確！+25 XP" : "再看一次正確語序")
                                    .font(.headline)
                                Spacer()
                                Button {
                                    speech.speak(item.fullSentence, language: "en")
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color(hex: "#7C3AED"))
                                }
                            }

                            Text(item.fullSentence)
                                .font(.body.weight(.semibold))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            Label(item.grammarPoint, systemImage: "book.closed.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#7C3AED"))

                            Text(item.explanationZh)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)

                            Button {
                                aiChallengeTarget = item
                            } label: {
                                Label("還有疑問？問 AI 英文助教", systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color(hex: "#2563EB").opacity(0.14), in: Capsule())
                                    .foregroundStyle(Color(hex: "#2563EB"))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)
                        .background((isCorrect ? Color.green : Color.red).opacity(0.11), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                        Button {
                            advanceChallenge()
                        } label: {
                            Text(currentIndex + 1 < challenges.count ? "下一題文法" : "重新開始本分類")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(hex: "#7C3AED"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("文法排排看")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if challenges.isEmpty {
                loadChallenges()
            }
        }
        .sheet(item: $aiChallengeTarget) { item in
            AskAITutorSheet(
                title: "文法提問：\(item.grammarPoint)",
                contextPrompt: "中文句意：\(item.promptZh)\n正確英文：\(item.fullSentence)\n文法考點：\(item.grammarPoint)\n干擾詞：\(item.distractors.joined(separator: ", "))\n基本解析：\(item.explanationZh)",
                quickQuestions: [
                    "為什麼這題不能用干擾詞（\(item.distractors.joined(separator: " / "))）？",
                    "請再給我 3 句同樣句型的生活實用例句",
                    "這個文法在多益或口說中常怎麼變形？"
                ]
            )
        }
    }

    private func loadChallenges() {
        let filtered = (selectedCategory == "全部題型")
            ? EpopCurriculum.grammarChallenges
            : EpopCurriculum.grammarChallenges.filter { $0.category == selectedCategory }
        challenges = filtered.shuffled()
        currentIndex = 0
        correctCount = 0
        setupTilesForCurrent()
    }

    private func setupTilesForCurrent() {
        checked = false
        isCorrect = false
        placedTiles = []
        guard let item = currentChallenge else {
            bankTiles = []
            return
        }
        let allTokens = (item.tokens + item.distractors).shuffled()
        bankTiles = allTokens.map { GrammarTile(text: $0) }
    }

    private func placeNextHintTile(for item: GrammarChallenge) {
        // Find first index where placedTiles diverges from item.tokens
        var matchPrefix = 0
        while matchPrefix < placedTiles.count && matchPrefix < item.tokens.count {
            if placedTiles[matchPrefix].text == item.tokens[matchPrefix] {
                matchPrefix += 1
            } else {
                break
            }
        }
        withAnimation(.spring(duration: 0.25)) {
            if matchPrefix < placedTiles.count {
                let wrongTail = placedTiles[matchPrefix...]
                bankTiles.append(contentsOf: wrongTail)
                placedTiles.removeSubrange(matchPrefix...)
            }
            if matchPrefix < item.tokens.count {
                let needed = item.tokens[matchPrefix]
                if let idx = bankTiles.firstIndex(where: { $0.text == needed }) {
                    let tile = bankTiles.remove(at: idx)
                    placedTiles.append(tile)
                }
            }
        }
    }

    private func checkSentence(for item: GrammarChallenge) {
        checked = true
        let userSentence = placedTiles.map(\.text).joined(separator: " ")
        isCorrect = (userSentence == item.fullSentence)
        if isCorrect {
            correctCount += 1
            appState.awardXP(25, skill: .grammar)
        } else {
            appState.recordMistake(
                id: "grammar_\(item.id)",
                category: .grammar,
                prompt: item.promptZh,
                promptZh: "文法考點：\(item.grammarPoint)",
                correctAnswer: item.fullSentence,
                wrongAnswer: userSentence,
                explanationZh: item.explanationZh
            )
        }
        speech.speak(item.fullSentence, language: "en")
    }

    private func advanceChallenge() {
        if currentIndex + 1 < challenges.count {
            currentIndex += 1
            setupTilesForCurrent()
        } else {
            loadChallenges()
        }
    }
}
