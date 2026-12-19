import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class AppState: ObservableObject {
    @Published var builtInDecks: [VocabDeck] = []
    @Published var customDecks: [CustomDeckRecord] = []
    @Published var progressMap: [Int: WordProgress] = [:]
    @Published var stats: DailyStudyStats = DailyStudyStats()
    @Published var mistakes: [MistakeRecord] = []

    @Published var activeDeckId: String = "b1"
    @Published var studyQueue: [VocabWord] = []
    @Published var deepLinkedWord: VocabWord? = nil

    // Widget studio preview preferences
    @Published var preferredTheme: WidgetThemeStyle = .paper
    @Published var preferredCasing: WordCasingStyle = .natural
    @Published var preferredRefresh: WidgetRefreshInterval = .hourly
    @Published var speechAccent: SpeechAccent = .us
    @Published var speechSlowMode: Bool = false

    private let store = SharedStore.shared
    private let db = VocabDatabase.shared

    init() {
        reloadAll()
    }

    func reloadAll() {
        builtInDecks = db.fetchBuiltInDecks()
        customDecks = store.loadCustomDecks()
        progressMap = store.loadAllProgress()
        stats = store.loadStats()
        mistakes = store.loadMistakes()

        activeDeckId = store.activeDeckId
        preferredTheme = store.preferredTheme
        preferredCasing = store.preferredCasing
        preferredRefresh = store.preferredRefreshInterval
        speechAccent = store.speechAccent
        speechSlowMode = store.speechSlowMode

        rebuildStudyQueue()
    }

    var allDecks: [VocabDeck] {
        var result = builtInDecks
        let startOrder = (builtInDecks.map(\.sortOrder).max() ?? 10) + 1
        for (idx, custom) in customDecks.enumerated() {
            result.append(custom.toVocabDeck(sortOrder: startOrder + idx))
        }
        return result
    }

    var activeDeck: VocabDeck? {
        allDecks.first(where: { $0.id == activeDeckId }) ?? builtInDecks.first
    }

    var savedWords: [VocabWord] {
        progressMap.values
            .filter { $0.isBookmarked }
            .sorted { ($0.lastReviewedAt ?? .distantPast) > ($1.lastReviewedAt ?? .distantPast) }
            .compactMap { store.resolveWord(byId: $0.wordId) }
    }

    var totalMasteredCount: Int {
        progressMap.values.filter { $0.isMastered }.count
    }

    func selectActiveDeck(_ deckId: String) {
        activeDeckId = deckId
        store.activeDeckId = deckId
        rebuildStudyQueue()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func updateWidgetPreferences(
        theme: WidgetThemeStyle? = nil,
        casing: WordCasingStyle? = nil,
        refresh: WidgetRefreshInterval? = nil
    ) {
        if let theme {
            preferredTheme = theme
            store.preferredTheme = theme
        }
        if let casing {
            preferredCasing = casing
            store.preferredCasing = casing
        }
        if let refresh {
            preferredRefresh = refresh
            store.preferredRefreshInterval = refresh
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func updateSpeechSettings(accent: SpeechAccent? = nil, slowMode: Bool? = nil) {
        if let accent {
            speechAccent = accent
            store.speechAccent = accent
        }
        if let slowMode {
            speechSlowMode = slowMode
            store.speechSlowMode = slowMode
        }
    }

    func updateDailyGoal(_ goal: Int) {
        stats.dailyGoal = max(5, min(100, goal))
        store.saveStats(stats)
    }

    // MARK: - Study Queue & SM-2 Reviews

    func rebuildStudyQueue(limit: Int = 25) {
        let now = Date()
        var queue: [VocabWord] = []
        var seen = Set<Int>()

        if activeDeckId == "saved" {
            for word in savedWords {
                if seen.insert(word.id).inserted {
                    queue.append(word)
                }
            }
        } else if activeDeckId.hasPrefix("custom_") {
            if let custom = customDecks.first(where: { $0.id == activeDeckId }) {
                let due = custom.words.filter { w in
                    guard let p = progressMap[w.id] else { return false }
                    return p.lastReviewedAt != nil && p.dueAt <= now && !p.isMastered
                }
                let unseen = custom.words.filter { progressMap[$0.id]?.lastReviewedAt == nil }
                for w in (due + unseen + custom.words) where queue.count < limit {
                    if seen.insert(w.id).inserted {
                        queue.append(w)
                    }
                }
            }
        } else {
            // Due cards first for active deck
            let dueIds = progressMap.values
                .filter { $0.lastReviewedAt != nil && $0.dueAt <= now && !$0.isMastered }
                .sorted { $0.dueAt < $1.dueAt }
                .map(\.wordId)
            for id in dueIds where queue.count < limit {
                if let w = store.resolveWord(byId: id),
                   (activeDeckId == "all" || w.deckId == activeDeckId),
                   seen.insert(w.id).inserted {
                    queue.append(w)
                }
            }
            // Fill remaining slots with fresh words from active deck
            let candidates = db.fetchWords(inDeck: activeDeckId, limit: 150, offset: 0)
            for w in candidates where queue.count < limit {
                if progressMap[w.id]?.isMastered != true && seen.insert(w.id).inserted {
                    queue.append(w)
                }
            }
            if queue.isEmpty {
                queue = Array(candidates.prefix(limit))
            }
        }

        studyQueue = queue
    }

    func reviewWord(_ word: VocabWord, rating: ReviewRating) {
        let updated = SM2Engine.apply(rating: rating, to: progressMap[word.id], wordId: word.id)
        progressMap[word.id] = updated
        store.saveAllProgress(progressMap)
        stats = store.recordStudyActivity(count: 1)

        if let idx = studyQueue.firstIndex(where: { $0.id == word.id }) {
            let item = studyQueue.remove(at: idx)
            if rating == .again {
                let insertPos = min(3, studyQueue.count)
                studyQueue.insert(item, at: insertPos)
            }
        }
        if studyQueue.count < 5 {
            appendMoreFreshWords()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func appendMoreFreshWords() {
        let existingIds = Set(studyQueue.map(\.id))
        let randomBatch = db.fetchRandomWords(inDeck: activeDeckId.hasPrefix("custom_") || activeDeckId == "saved" ? "b1" : activeDeckId, count: 12)
        for w in randomBatch where !existingIds.contains(w.id) && progressMap[w.id]?.isMastered != true {
            studyQueue.append(w)
        }
    }

    func toggleBookmark(for word: VocabWord) {
        var entry = progressMap[word.id] ?? WordProgress(wordId: word.id)
        entry.isBookmarked.toggle()
        progressMap[word.id] = entry
        store.saveAllProgress(progressMap)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func isBookmarked(_ wordId: Int) -> Bool {
        progressMap[wordId]?.isBookmarked == true
    }

    func isMastered(_ wordId: Int) -> Bool {
        progressMap[wordId]?.isMastered == true
    }

    func toggleMastered(for word: VocabWord) {
        var entry = progressMap[word.id] ?? WordProgress(wordId: word.id)
        entry.isMastered.toggle()
        entry.lastReviewedAt = Date()
        progressMap[word.id] = entry
        store.saveAllProgress(progressMap)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Quiz & Pronunciation Stats

    func recordQuizResult(correct: Bool) {
        stats = store.recordStudyActivity(count: 1)
        stats.quizAttemptTotal += 1
        if correct {
            stats.quizCorrectTotal += 1
        }
        store.saveStats(stats)
    }

    func recordPronunciationResult(word: VocabWord, matched: Bool) {
        stats = store.recordStudyActivity(count: 1)
        if matched {
            stats.pronunciationStreak += 1
            stats.pronunciationBestStreak = max(stats.pronunciationBestStreak, stats.pronunciationStreak)
            var entry = progressMap[word.id] ?? WordProgress(wordId: word.id)
            entry.pronunciationCorrectCount += 1
            entry.lastReviewedAt = Date()
            progressMap[word.id] = entry
            store.saveAllProgress(progressMap)
        } else {
            stats.pronunciationStreak = 0
        }
        store.saveStats(stats)
    }

    func quizWords(forDeck deckId: String, count: Int = 10) -> [VocabWord] {
        if deckId == "saved" {
            let pool = savedWords.shuffled()
            if pool.count >= 4 { return Array(pool.prefix(count)) }
            return db.fetchRandomWords(inDeck: "b1", count: count)
        }
        if deckId.hasPrefix("custom_"),
           let custom = customDecks.first(where: { $0.id == deckId }),
           custom.words.count >= 4 {
            return Array(custom.words.shuffled().prefix(count))
        }
        return db.fetchRandomWords(inDeck: deckId, count: count)
    }

    func distractorWords(for target: VocabWord, count: Int = 3) -> [VocabWord] {
        let deckToQuery = target.deckId.hasPrefix("custom_") ? (target.isJapanese ? "jp" : "b1") : target.deckId
        return db.fetchRandomWords(inDeck: deckToQuery, count: count, excludingId: target.id)
    }

    // MARK: - Custom Decks CRUD & CSV Import/Export

    @discardableResult
    func createCustomDeck(name: String, subtitle: String, language: String, accentHex: String) -> CustomDeckRecord {
        let record = CustomDeckRecord(
            id: "custom_\(UUID().uuidString.prefix(8).lowercased())",
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
            language: language,
            accentHex: accentHex,
            createdAt: Date(),
            words: []
        )
        customDecks.insert(record, at: 0)
        store.saveCustomDecks(customDecks)
        WidgetCenter.shared.reloadAllTimelines()
        return record
    }

    func deleteCustomDeck(id: String) {
        customDecks.removeAll { $0.id == id }
        store.saveCustomDecks(customDecks)
        if activeDeckId == id {
            selectActiveDeck("b1")
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func addWord(
        toCustomDeck deckId: String,
        word: String,
        phonetic: String,
        meaning: String,
        example: String
    ) {
        guard let idx = customDecks.firstIndex(where: { $0.id == deckId }) else { return }
        let cleanedWord = word.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedMeaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedWord.isEmpty, !cleanedMeaning.isEmpty else { return }

        let newId = store.allocateCustomWordId()
        let rank = customDecks[idx].words.count + 1
        let item = VocabWord(
            id: newId,
            deckId: deckId,
            rankInDeck: rank,
            word: cleanedWord,
            phonetic: phonetic.trimmingCharacters(in: .whitespacesAndNewlines),
            romaji: "",
            pos: "",
            shortMeaning: cleanedMeaning,
            fullMeaning: cleanedMeaning,
            englishDef: "",
            exampleEn: example.trimmingCharacters(in: .whitespacesAndNewlines),
            exampleZh: "",
            synonyms: "",
            wordForms: "",
            tags: "自訂",
            language: customDecks[idx].language
        )
        customDecks[idx].words.insert(item, at: 0)
        store.saveCustomDecks(customDecks)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func deleteCustomWord(wordId: Int, fromDeck deckId: String) {
        guard let idx = customDecks.firstIndex(where: { $0.id == deckId }) else { return }
        customDecks[idx].words.removeAll { $0.id == wordId }
        store.saveCustomDecks(customDecks)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Imports lines formatted as `word, meaning[, phonetic[, example]]` or tab-separated.
    @discardableResult
    func bulkImportWords(intoCustomDeck deckId: String, rawText: String) -> Int {
        guard let idx = customDecks.firstIndex(where: { $0.id == deckId }) else { return 0 }
        let lines = rawText.components(separatedBy: .newlines)
        var added = 0
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }
            let parts: [String]
            if trimmed.contains("\t") {
                parts = trimmed.components(separatedBy: "\t")
            } else if trimmed.contains(",") {
                parts = trimmed.components(separatedBy: ",")
            } else if trimmed.contains("，") {
                parts = trimmed.components(separatedBy: "，")
            } else if trimmed.contains(":") {
                parts = trimmed.components(separatedBy: ":")
            } else {
                continue
            }
            guard parts.count >= 2 else { continue }
            let w = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let m = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            let p = parts.count >= 3 ? parts[2].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            let ex = parts.count >= 4 ? parts[3].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            guard !w.isEmpty, !m.isEmpty else { continue }

            let newId = store.allocateCustomWordId()
            let item = VocabWord(
                id: newId,
                deckId: deckId,
                rankInDeck: customDecks[idx].words.count + 1,
                word: w,
                phonetic: p,
                romaji: "",
                pos: "",
                shortMeaning: m,
                fullMeaning: m,
                englishDef: "",
                exampleEn: ex,
                exampleZh: "",
                synonyms: "",
                wordForms: "",
                tags: "自訂",
                language: customDecks[idx].language
            )
            customDecks[idx].words.append(item)
            added += 1
        }
        if added > 0 {
            store.saveCustomDecks(customDecks)
            WidgetCenter.shared.reloadAllTimelines()
        }
        return added
    }

    func exportDeckCSV(deckId: String) -> String {
        let words: [VocabWord]
        if let custom = customDecks.first(where: { $0.id == deckId }) {
            words = custom.words
        } else if deckId == "saved" {
            words = savedWords
        } else {
            words = db.fetchWords(inDeck: deckId, limit: 500, offset: 0)
        }
        var lines = ["word,meaning,phonetic,example"]
        for w in words {
            let row = [w.word, w.shortMeaning, w.phonetic, w.exampleEn]
                .map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" }
                .joined(separator: ",")
            lines.append(row)
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Deep Link from Lock Screen / Home Screen Widget

    func handleDeepLink(_ url: URL) {
        guard url.scheme == AppConfig.urlScheme else { return }
        if url.host == "word", let idStr = url.pathComponents.last, let wordId = Int(idStr) {
            if let found = store.resolveWord(byId: wordId) {
                deepLinkedWord = found
            }
        }
    }

    func masteredCount(inDeck deckId: String) -> Int {
        var count = 0
        for (wordId, prog) in progressMap where prog.isMastered {
            if let w = store.resolveWord(byId: wordId), w.deckId == deckId {
                count += 1
            }
        }
        return count
    }

    // MARK: - Epop Gamification (XP, CEFR 10-Level Indicator & Placement Test)

    var effectiveEstimatedVocab: Int {
        stats.estimatedVocabSize + totalMasteredCount * 3 + (stats.totalXP / 25)
    }

    var currentCEFRLevel: CEFRVocabLevel {
        CEFRVocabLevel.evaluate(estimatedWords: effectiveEstimatedVocab)
    }

    var unresolvedMistakes: [MistakeRecord] {
        mistakes.filter { !$0.isResolved }.sorted { $0.lastMissedAt > $1.lastMissedAt }
    }

    func awardXP(_ amount: Int, skill: StudySkillArea, countAsStudyActivity: Bool = true) {
        if countAsStudyActivity {
            stats = store.recordStudyActivity(count: 1)
        }
        stats.totalXP += amount
        switch skill {
        case .vocab: stats.vocabXP += amount
        case .grammar: stats.grammarXP += amount
        case .listening: stats.listeningXP += amount
        case .speaking: stats.speakingXP += amount
        }
        store.saveStats(stats)
    }

    func savePlacementResult(estimatedWords: Int, recommendedDeckId: String) {
        stats = store.recordStudyActivity(count: 5)
        stats.estimatedVocabSize = estimatedWords
        stats.placementCompleted = true
        stats.placementRecommendedDeckId = recommendedDeckId
        stats.totalXP += 100
        stats.vocabXP += 100
        store.saveStats(stats)
        selectActiveDeck(recommendedDeckId)
    }

    // MARK: - Epop Mistake Notebook (錯題筆記本)

    func recordMistake(
        id: String,
        category: MistakeCategory,
        prompt: String,
        promptZh: String,
        correctAnswer: String,
        wrongAnswer: String,
        explanationZh: String,
        wordId: Int? = nil
    ) {
        if let idx = mistakes.firstIndex(where: { $0.id == id }) {
            mistakes[idx].mistakeCount += 1
            mistakes[idx].lastWrongAnswer = wrongAnswer
            mistakes[idx].lastMissedAt = Date()
            mistakes[idx].isResolved = false
        } else {
            let record = MistakeRecord(
                id: id,
                category: category,
                prompt: prompt,
                promptZh: promptZh,
                correctAnswer: correctAnswer,
                lastWrongAnswer: wrongAnswer,
                explanationZh: explanationZh,
                wordId: wordId,
                mistakeCount: 1,
                lastMissedAt: Date(),
                isResolved: false
            )
            mistakes.insert(record, at: 0)
        }
        store.saveMistakes(mistakes)
    }

    func resolveMistake(id: String) {
        guard let idx = mistakes.firstIndex(where: { $0.id == id }) else { return }
        mistakes[idx].isResolved = true
        store.saveMistakes(mistakes)
        awardXP(15, skill: .vocab, countAsStudyActivity: false)
    }

    func deleteMistake(id: String) {
        mistakes.removeAll { $0.id == id }
        store.saveMistakes(mistakes)
    }

    func lookupDialogueWord(_ rawToken: String) -> VocabWord? {
        if let exact = db.fetchWord(exactLower: rawToken) {
            return exact
        }
        // Try basic lemmatization fallback (strip trailing -s / -ed / -ing)
        let cleaned = rawToken.lowercased().trimmingCharacters(in: CharacterSet.letters.inverted)
        var candidates: [String] = []
        if cleaned.hasSuffix("ing") {
            let base = String(cleaned.dropLast(3))
            candidates.append(base)
            candidates.append(base + "e")
        }
        if cleaned.hasSuffix("ed") {
            candidates.append(String(cleaned.dropLast(2)))
            candidates.append(String(cleaned.dropLast(1)))
        }
        if cleaned.hasSuffix("es") {
            candidates.append(String(cleaned.dropLast(2)))
        }
        if cleaned.hasSuffix("s") {
            candidates.append(String(cleaned.dropLast(1)))
        }
        for cand in candidates where cand.count >= 2 {
            if let found = db.fetchWord(exactLower: cand) {
                return found
            }
        }
        return nil
    }
}

