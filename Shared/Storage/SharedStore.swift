import Foundation

/// Persists user progress, custom decks, bookmarks, daily streak, and widget offsets.
/// Automatically uses the App Group container when configured (paid Apple Developer account)
/// and gracefully falls back to standard container storage (free Apple ID Personal Team).
final class SharedStore: @unchecked Sendable {
    static let shared = SharedStore()

    private let lock = NSLock()
    private let defaults: UserDefaults
    private let storageDir: URL

    private enum Keys {
        static let activeDeckId = "active_deck_id"
        static let widgetTheme = "widget_theme"
        static let widgetCasing = "widget_casing"
        static let widgetRefreshMinutes = "widget_refresh_minutes"
        static let speechAccent = "speech_accent"
        static let speechSlowMode = "speech_slow_mode"
        static let widgetSlotOffsetPrefix = "widget_slot_offset_"
        static let nextCustomWordId = "next_custom_word_id"
    }

    private init() {
        if let groupURL = AppConfig.sharedContainerURL,
           let groupDefaults = UserDefaults(suiteName: AppConfig.appGroupID) {
            self.defaults = groupDefaults
            self.storageDir = groupURL.appendingPathComponent("WidgetVocabData", isDirectory: true)
        } else {
            self.defaults = .standard
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.storageDir = docs.appendingPathComponent("WidgetVocabData", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: storageDir, withIntermediateDirectories: true)
    }

    // MARK: - Lightweight Preferences

    var activeDeckId: String {
        get { defaults.string(forKey: Keys.activeDeckId) ?? "b1" }
        set { defaults.set(newValue, forKey: Keys.activeDeckId) }
    }

    var preferredTheme: WidgetThemeStyle {
        get {
            guard let raw = defaults.string(forKey: Keys.widgetTheme),
                  let style = WidgetThemeStyle(rawValue: raw) else { return .paper }
            return style
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.widgetTheme) }
    }

    var preferredCasing: WordCasingStyle {
        get {
            guard let raw = defaults.string(forKey: Keys.widgetCasing),
                  let style = WordCasingStyle(rawValue: raw) else { return .natural }
            return style
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.widgetCasing) }
    }

    var preferredRefreshInterval: WidgetRefreshInterval {
        get {
            let val = defaults.integer(forKey: Keys.widgetRefreshMinutes)
            return WidgetRefreshInterval(rawValue: val) ?? .hourly
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.widgetRefreshMinutes) }
    }

    var speechAccent: SpeechAccent {
        get {
            guard let raw = defaults.string(forKey: Keys.speechAccent),
                  let accent = SpeechAccent(rawValue: raw) else { return .us }
            return accent
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.speechAccent) }
    }

    var speechSlowMode: Bool {
        get { defaults.bool(forKey: Keys.speechSlowMode) }
        set { defaults.set(newValue, forKey: Keys.speechSlowMode) }
    }

    // MARK: - Widget Interactive Step Offsets (per deck + slot so multiple widgets show different words!)

    func widgetOffset(deckId: String, slot: Int) -> Int {
        defaults.integer(forKey: "\(Keys.widgetSlotOffsetPrefix)\(deckId)_\(slot)")
    }

    @discardableResult
    func advanceWidgetOffset(deckId: String, slot: Int, by delta: Int = 1) -> Int {
        let key = "\(Keys.widgetSlotOffsetPrefix)\(deckId)_\(slot)"
        let next = defaults.integer(forKey: key) + delta
        defaults.set(next, forKey: key)
        return next
    }

    // MARK: - Progress Map

    private var progressFileURL: URL { storageDir.appendingPathComponent("progress.json") }
    private var customDecksFileURL: URL { storageDir.appendingPathComponent("custom_decks.json") }
    private var statsFileURL: URL { storageDir.appendingPathComponent("stats.json") }
    private var mistakesFileURL: URL { storageDir.appendingPathComponent("mistakes.json") }

    func loadMistakes() -> [MistakeRecord] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: mistakesFileURL),
              let decoded = try? JSONDecoder().decode([MistakeRecord].self, from: data) else {
            return []
        }
        return decoded
    }

    func saveMistakes(_ mistakes: [MistakeRecord]) {
        lock.lock()
        defer { lock.unlock() }
        if let data = try? JSONEncoder().encode(mistakes) {
            try? data.write(to: mistakesFileURL, options: .atomic)
        }
    }

    func loadAllProgress() -> [Int: WordProgress] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: progressFileURL),
              let decoded = try? JSONDecoder().decode([Int: WordProgress].self, from: data) else {
            return [:]
        }
        return decoded
    }

    func saveAllProgress(_ map: [Int: WordProgress]) {
        lock.lock()
        defer { lock.unlock() }
        if let data = try? JSONEncoder().encode(map) {
            try? data.write(to: progressFileURL, options: .atomic)
        }
    }

    func markWordMastered(wordId: Int, mastered: Bool = true) {
        var map = loadAllProgress()
        var entry = map[wordId] ?? WordProgress(wordId: wordId)
        entry.isMastered = mastered
        entry.lastReviewedAt = Date()
        if mastered {
            entry.repetitions = max(entry.repetitions, 3)
            entry.intervalDays = max(entry.intervalDays, 14)
            entry.dueAt = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
        }
        map[wordId] = entry
        saveAllProgress(map)
    }

    func toggleBookmark(wordId: Int) -> Bool {
        var map = loadAllProgress()
        var entry = map[wordId] ?? WordProgress(wordId: wordId)
        entry.isBookmarked.toggle()
        map[wordId] = entry
        saveAllProgress(map)
        return entry.isBookmarked
    }

    // MARK: - Daily Stats

    func loadStats() -> DailyStudyStats {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: statsFileURL),
              var stats = try? JSONDecoder().decode(DailyStudyStats.self, from: data) else {
            return DailyStudyStats()
        }
        let todayKey = Self.dayKey(for: Date())
        if stats.lastStudyDayKey != todayKey {
            stats.reviewedToday = 0
            // Reset streak if missed yesterday
            if let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()),
               stats.lastStudyDayKey != Self.dayKey(for: yesterday),
               !stats.lastStudyDayKey.isEmpty {
                stats.currentStreak = 0
            }
        }
        return stats
    }

    func saveStats(_ stats: DailyStudyStats) {
        lock.lock()
        defer { lock.unlock() }
        if let data = try? JSONEncoder().encode(stats) {
            try? data.write(to: statsFileURL, options: .atomic)
        }
    }

    @discardableResult
    func recordStudyActivity(count: Int = 1) -> DailyStudyStats {
        var stats = loadStats()
        let todayKey = Self.dayKey(for: Date())
        if stats.lastStudyDayKey != todayKey {
            if let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()),
               stats.lastStudyDayKey == Self.dayKey(for: yesterday) {
                stats.currentStreak += 1
            } else {
                stats.currentStreak = max(1, stats.currentStreak == 0 ? 1 : stats.currentStreak)
            }
            stats.longestStreak = max(stats.longestStreak, stats.currentStreak)
            stats.lastStudyDayKey = todayKey
            stats.reviewedToday = 0
        }
        stats.reviewedToday += count
        stats.totalReviews += count
        saveStats(stats)
        return stats
    }

    static func dayKey(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    // MARK: - Custom Decks

    func loadCustomDecks() -> [CustomDeckRecord] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: customDecksFileURL),
              let decoded = try? JSONDecoder().decode([CustomDeckRecord].self, from: data) else {
            return []
        }
        return decoded
    }

    func saveCustomDecks(_ decks: [CustomDeckRecord]) {
        lock.lock()
        defer { lock.unlock() }
        if let data = try? JSONEncoder().encode(decks) {
            try? data.write(to: customDecksFileURL, options: .atomic)
        }
    }

    func allocateCustomWordId() -> Int {
        lock.lock()
        defer { lock.unlock() }
        let current = defaults.integer(forKey: Keys.nextCustomWordId)
        let next = (current >= 0) ? -1 : (current - 1)
        defaults.set(next, forKey: Keys.nextCustomWordId)
        return next
    }

    // MARK: - Unified Word Resolution (Built-in + Custom + Saved)

    func resolveWord(byId id: Int) -> VocabWord? {
        if id > 0 {
            return VocabDatabase.shared.fetchWord(byId: id)
        }
        for deck in loadCustomDecks() {
            if let found = deck.words.first(where: { $0.id == id }) {
                return found
            }
        }
        return nil
    }

    /// Resolves a deterministic word for a widget given deckId, time slot index, and user manual step offset.
    /// Automatically skips mastered words when possible and spreads multiple widget slots cleanly apart.
    func wordForWidget(deckId: String, timeSlot: Int, widgetSlot: Int) -> VocabWord {
        let manualOffset = widgetOffset(deckId: deckId, slot: widgetSlot)
        // Spread slots using prime stride (137) so adding 2 or 3 widgets on Lock Screen NEVER shows duplicates!
        let slotSpread = max(0, widgetSlot - 1) * 137
        let baseIndex = abs(timeSlot + manualOffset + slotSpread)

        if deckId == "saved" {
            let progress = loadAllProgress()
            let savedIds = progress.values
                .filter { $0.isBookmarked }
                .sorted { $0.wordId < $1.wordId }
                .map { $0.wordId }
            if !savedIds.isEmpty {
                let pickedId = savedIds[baseIndex % savedIds.count]
                if let w = resolveWord(byId: pickedId) {
                    return w
                }
            }
            // Fall back to B1 if user hasn't bookmarked any word yet
            return VocabDatabase.shared.fetchWord(inDeck: "b1", atIndex: baseIndex) ?? .previewSample
        }

        if deckId.hasPrefix("custom_") {
            if let custom = loadCustomDecks().first(where: { $0.id == deckId }), !custom.words.isEmpty {
                return custom.words[baseIndex % custom.words.count]
            }
            return VocabDatabase.shared.fetchWord(inDeck: "b1", atIndex: baseIndex) ?? .previewSample
        }

        // Built-in deck from SQLite — skip mastered words up to 6 probes
        let progressMap = loadAllProgress()
        let effectiveDeck = (deckId == "default") ? activeDeckId : deckId
        for probe in 0..<6 {
            if let candidate = VocabDatabase.shared.fetchWord(inDeck: effectiveDeck, atIndex: baseIndex + probe) {
                if progressMap[candidate.id]?.isMastered != true {
                    return candidate
                }
            }
        }
        return VocabDatabase.shared.fetchWord(inDeck: effectiveDeck, atIndex: baseIndex) ?? .previewSample
    }
}
