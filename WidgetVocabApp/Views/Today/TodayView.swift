import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared

    @State private var isRevealed = false
    @State private var selectedDetailWord: VocabWord? = nil
    @State private var showDeckPicker = false

    private var currentWord: VocabWord? {
        appState.studyQueue.first
    }

    private var progressRatio: Double {
        guard appState.stats.dailyGoal > 0 else { return 0 }
        return min(1.0, Double(appState.stats.reviewedToday) / Double(appState.stats.dailyGoal))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        headerStrip

                        if let word = currentWord {
                            flashcard(for: word)
                            ratingBar(for: word)
                        } else {
                            emptyStateView
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("詞瞥")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showDeckPicker = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: appState.activeDeck?.icon ?? "book.fill")
                                .font(.caption)
                            Text(appState.activeDeck?.cefr ?? "B1")
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(hex: "#B45309").opacity(0.12), in: Capsule())
                    }
                }
            }
            .sheet(isPresented: $showDeckPicker) {
                ActiveDeckPickerSheet()
                    .environmentObject(appState)
            }
            .sheet(item: $selectedDetailWord) { word in
                WordDetailSheet(word: word)
                    .environmentObject(appState)
            }
        }
    }

    // MARK: - Top Daily Goal & Streak Strip

    private var headerStrip: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: progressRatio)
                    .stroke(Color(hex: "#B45309"), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.45), value: progressRatio)
                Text("\(Int(progressRatio * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text(appState.activeDeck?.name ?? "B1 牛津核心")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("今日已學習 \(appState.stats.reviewedToday) / \(appState.stats.dailyGoal) 字")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                Text("\(appState.stats.currentStreak)")
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                Text("天")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.orange.opacity(0.12), in: Capsule())
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Editorial Flashcard

    private func flashcard(for word: VocabWord) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(word.tags.isEmpty ? (appState.activeDeck?.cefr ?? "VOCAB") : word.tagList.prefix(2).joined(separator: " ・ "))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(hex: "#B45309"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: "#B45309").opacity(0.12), in: Capsule())

                Spacer()

                Button {
                    appState.toggleBookmark(for: word)
                } label: {
                    Image(systemName: appState.isBookmarked(word.id) ? "bookmark.fill" : "bookmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(appState.isBookmarked(word.id) ? Color(hex: "#B45309") : .secondary)
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.05), in: Circle())
                }

                Button {
                    selectedDetailWord = word
                } label: {
                    Image(systemName: "info.circle")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.05), in: Circle())
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(word.formattedWord(style: appState.preferredCasing))
                    .font(.system(size: 38, weight: .bold, design: .serif))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    if !word.displayPhonetic.isEmpty {
                        Text(word.displayPhonetic)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if !word.pos.isEmpty {
                        Text(word.pos)
                            .font(.subheadline.italic())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 6)

            // Audio controls
            HStack(spacing: 10) {
                Button {
                    speech.speak(word.word, language: word.language, slow: false)
                } label: {
                    Label("標準發音", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color(hex: "#B45309"), in: Capsule())
                        .foregroundStyle(.white)
                }

                Button {
                    speech.speak(word.word, language: word.language, slow: true)
                } label: {
                    Label("慢速", systemImage: "tortoise.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Color.primary.opacity(0.07), in: Capsule())
                        .foregroundStyle(.primary)
                }
            }

            Divider()
                .padding(.vertical, 4)

            if isRevealed {
                VStack(alignment: .leading, spacing: 12) {
                    Text(word.fullMeaning)
                        .font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    if !word.englishDef.isEmpty {
                        Text(word.englishDef)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !word.exampleEn.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("實用例句")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color(hex: "#B45309"))
                                Spacer()
                                Button {
                                    speech.speak(word.exampleEn, language: word.language)
                                } label: {
                                    Image(systemName: "speaker.wave.1.fill")
                                        .font(.caption)
                                        .foregroundStyle(Color(hex: "#B45309"))
                                }
                            }
                            Text(word.exampleEn)
                                .font(.subheadline)
                            if !word.exampleZh.isEmpty {
                                Text(word.exampleZh)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if !word.synonymList.isEmpty {
                        HStack(spacing: 6) {
                            Text("同義詞")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ForEach(word.synonymList.prefix(3), id: \.self) { syn in
                                Text(syn)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.primary.opacity(0.06), in: Capsule())
                            }
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        isRevealed = true
                    }
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "eye.fill")
                            .font(.title2)
                            .foregroundStyle(Color(hex: "#B45309"))
                        Text("點一下顯示中文釋義與例句")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 38)
                    .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 14, y: 6)
    }

    // MARK: - SM-2 Rating Controls

    private func ratingBar(for word: VocabWord) -> some View {
        let currentProgress = appState.progressMap[word.id]
        return VStack(spacing: 10) {
            if isRevealed {
                HStack(spacing: 8) {
                    ForEach(ReviewRating.allCases) { rating in
                        Button {
                            withAnimation(.spring(duration: 0.25)) {
                                appState.reviewWord(word, rating: rating)
                                isRevealed = false
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Text(rating.title)
                                    .font(.subheadline.weight(.bold))
                                Text(SM2Engine.intervalPreviewText(for: rating, current: currentProgress))
                                    .font(.caption2)
                                    .opacity(0.85)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(ratingColor(rating).opacity(0.15), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(ratingColor(rating))
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        isRevealed = true
                    }
                } label: {
                    Text("查看答案")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color(hex: "#B45309"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
        }
    }

    private func ratingColor(_ rating: ReviewRating) -> Color {
        switch rating {
        case .again: return .red
        case .hard: return .orange
        case .good: return .green
        case .easy: return .blue
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 52))
                .foregroundStyle(.green)
            Text("目前卡組的字卡都複習完囉！")
                .font(.headline)
            Text("你可以切換其他級別單字庫，或點擊下方按鈕重新抽一批新字。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("重新載入字卡") {
                appState.rebuildStudyQueue()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Active Deck Picker Sheet

private struct ActiveDeckPickerSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("內建分級字庫") {
                    ForEach(appState.builtInDecks) { deck in
                        deckRow(deck)
                    }
                }
                Section("個人單字本") {
                    Button {
                        appState.selectActiveDeck("saved")
                        dismiss()
                    } label: {
                        HStack {
                            Label("我的收藏生字本", systemImage: "bookmark.fill")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(appState.savedWords.count) 字")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if appState.activeDeckId == "saved" {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color(hex: "#B45309"))
                            }
                        }
                    }

                    ForEach(appState.customDecks) { custom in
                        let deck = custom.toVocabDeck(sortOrder: 99)
                        deckRow(deck)
                    }
                }
            }
            .navigationTitle("選擇學習卡組")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func deckRow(_ deck: VocabDeck) -> some View {
        Button {
            appState.selectActiveDeck(deck.id)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: deck.icon)
                    .foregroundStyle(deck.accentColor)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(deck.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(deck.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(deck.wordCount)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                if appState.activeDeckId == deck.id {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color(hex: "#B45309"))
                }
            }
        }
    }
}
