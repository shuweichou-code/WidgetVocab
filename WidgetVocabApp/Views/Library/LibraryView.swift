import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared

    @State private var searchText = ""
    @State private var searchResults: [VocabWord] = []
    @State private var selectedWord: VocabWord? = nil
    @State private var showCreateDeck = false

    var body: some View {
        NavigationStack {
            List {
                if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section("全庫即時搜尋（\(searchResults.count) 筆）") {
                        if searchResults.isEmpty {
                            Text("找不到符合「\(searchText)」的單字")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(searchResults) { word in
                                wordSearchRow(word)
                            }
                        }
                    }
                } else {
                    Section("我的單字本與自訂卡組") {
                        NavigationLink {
                            DeckDetailView(deck: VocabDeck(
                                id: "saved",
                                name: "我的收藏生字本",
                                subtitle: "在字卡或查字時點書籤收藏的單字",
                                cefr: "收藏",
                                language: "en",
                                icon: "bookmark.fill",
                                accentHex: "#B45309",
                                sortOrder: 0,
                                wordCount: appState.savedWords.count,
                                isCustom: false
                            ))
                            .environmentObject(appState)
                        } label: {
                            deckRowContent(
                                icon: "bookmark.fill",
                                color: Color(hex: "#B45309"),
                                name: "我的收藏生字本",
                                subtitle: "點書籤即可加入，也能指定給小工具輪播",
                                count: appState.savedWords.count,
                                isActive: appState.activeDeckId == "saved"
                            )
                        }

                        ForEach(appState.customDecks) { record in
                            let deck = record.toVocabDeck(sortOrder: 99)
                            NavigationLink {
                                DeckDetailView(deck: deck)
                                    .environmentObject(appState)
                            } label: {
                                deckRowContent(
                                    icon: deck.icon,
                                    color: deck.accentColor,
                                    name: deck.name,
                                    subtitle: deck.subtitle,
                                    count: deck.wordCount,
                                    isActive: appState.activeDeckId == deck.id
                                )
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    appState.deleteCustomDeck(id: record.id)
                                } label: {
                                    Label("刪除", systemImage: "trash")
                                }
                            }
                        }

                        Button {
                            showCreateDeck = true
                        } label: {
                            Label("建立新自訂卡組（無數量上限）", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(hex: "#B45309"))
                        }
                    }

                    Section("內建分級字庫（共 14,756 字・完全離線）") {
                        ForEach(appState.builtInDecks) { deck in
                            NavigationLink {
                                DeckDetailView(deck: deck)
                                    .environmentObject(appState)
                            } label: {
                                deckRowContent(
                                    icon: deck.icon,
                                    color: deck.accentColor,
                                    name: deck.name,
                                    subtitle: deck.subtitle,
                                    count: deck.wordCount,
                                    isActive: appState.activeDeckId == deck.id
                                )
                            }
                        }
                    }
                }
            }
            .navigationTitle("單字庫")
            .searchable(text: $searchText, prompt: "搜尋英文、日文、音標或中文釋義…")
            .onChange(of: searchText) { _, newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    searchResults = []
                } else {
                    var found = VocabDatabase.shared.searchWords(query: trimmed, limit: 60)
                    // Also search custom decks
                    let lower = trimmed.lowercased()
                    for deck in appState.customDecks {
                        for w in deck.words {
                            if w.word.lowercased().contains(lower) || w.shortMeaning.contains(trimmed) {
                                found.insert(w, at: 0)
                            }
                        }
                    }
                    searchResults = found
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateDeck = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateDeck) {
                CreateCustomDeckSheet()
                    .environmentObject(appState)
            }
            .sheet(item: $selectedWord) { word in
                WordDetailSheet(word: word)
                    .environmentObject(appState)
            }
        }
    }

    private func deckRowContent(
        icon: String,
        color: Color,
        name: String,
        subtitle: String,
        count: Int,
        isActive: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                    if isActive {
                        Text("學習中")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Color(hex: "#B45309").opacity(0.14), in: Capsule())
                            .foregroundStyle(Color(hex: "#B45309"))
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text("\(count)")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    private func wordSearchRow(_ word: VocabWord) -> some View {
        Button {
            selectedWord = word
        } label: {
            HStack {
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
                        .foregroundStyle(Color(hex: "#B45309"))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
