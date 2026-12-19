import SwiftUI

struct DeckDetailView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared

    let deck: VocabDeck

    @State private var words: [VocabWord] = []
    @State private var filterText = ""
    @State private var loadedCount = 80
    @State private var selectedWord: VocabWord? = nil
    @State private var showAddWord = false
    @State private var showBulkImport = false

    private var displayedWords: [VocabWord] {
        let trimmed = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
        if deck.id == "saved" {
            let base = appState.savedWords
            guard !trimmed.isEmpty else { return base }
            return base.filter { $0.word.localizedCaseInsensitiveContains(trimmed) || $0.shortMeaning.contains(trimmed) }
        }
        if deck.isCustom {
            let base = appState.customDecks.first(where: { $0.id == deck.id })?.words ?? []
            guard !trimmed.isEmpty else { return base }
            return base.filter { $0.word.localizedCaseInsensitiveContains(trimmed) || $0.shortMeaning.contains(trimmed) }
        }
        if !trimmed.isEmpty {
            return VocabDatabase.shared.searchWords(query: trimmed, deckId: deck.id, limit: 80)
        }
        return words
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(deck.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 10) {
                        Button {
                            appState.selectActiveDeck(deck.id)
                        } label: {
                            Label(
                                appState.activeDeckId == deck.id ? "已是目前學習卡組" : "設為學習與小工具卡組",
                                systemImage: appState.activeDeckId == deck.id ? "checkmark.circle.fill" : "star.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(deck.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(deck.accentColor)
                        }
                        .buttonStyle(.plain)

                        ShareLink(item: appState.exportDeckCSV(deckId: deck.id)) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.subheadline.weight(.semibold))
                                .frame(width: 42, height: 40)
                                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    if deck.isCustom {
                        HStack(spacing: 10) {
                            Button {
                                showAddWord = true
                            } label: {
                                Label("新增單字", systemImage: "plus")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                showBulkImport = true
                            } label: {
                                Label("批次匯入 CSV / 文字", systemImage: "doc.text.fill")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section("單字列表（顯示 \(displayedWords.count) 筆）") {
                if displayedWords.isEmpty {
                    Text(deck.isCustom ? "尚無單字，點擊上方「新增單字」或「批次匯入」開始建立！" : "此分類暫無符合的單字")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(displayedWords) { word in
                        Button {
                            selectedWord = word
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(word.word)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        if !word.shortPhonetic.isEmpty {
                                            Text(word.shortPhonetic)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        if appState.isMastered(word.id) {
                                            Image(systemName: "checkmark.seal.fill")
                                                .font(.caption)
                                                .foregroundStyle(.green)
                                        }
                                    }
                                    Text(word.shortMeaning)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button {
                                    speech.speak(word.word, language: word.language)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.subheadline)
                                        .foregroundStyle(deck.accentColor)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            if deck.isCustom {
                                Button(role: .destructive) {
                                    appState.deleteCustomWord(wordId: word.id, fromDeck: deck.id)
                                } label: {
                                    Label("刪除", systemImage: "trash")
                                }
                            } else {
                                Button {
                                    appState.toggleBookmark(for: word)
                                } label: {
                                    Label(appState.isBookmarked(word.id) ? "取消收藏" : "收藏", systemImage: "bookmark")
                                }
                                .tint(Color(hex: "#B45309"))
                            }
                        }
                    }

                    if !deck.isCustom && deck.id != "saved" && filterText.isEmpty && words.count < deck.wordCount {
                        Button("載入更多單字…") {
                            loadedCount += 100
                            words = VocabDatabase.shared.fetchWords(inDeck: deck.id, limit: loadedCount, offset: 0)
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(deck.accentColor)
                    }
                }
            }
        }
        .navigationTitle(deck.name)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $filterText, prompt: "在此卡組中篩選…")
        .onAppear {
            if !deck.isCustom && deck.id != "saved" && words.isEmpty {
                words = VocabDatabase.shared.fetchWords(inDeck: deck.id, limit: loadedCount, offset: 0)
            }
        }
        .sheet(item: $selectedWord) { word in
            WordDetailSheet(word: word)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showAddWord) {
            AddCustomWordSheet(deckId: deck.id)
                .environmentObject(appState)
        }
        .sheet(isPresented: $showBulkImport) {
            BulkImportSheet(deckId: deck.id)
                .environmentObject(appState)
        }
    }
}
