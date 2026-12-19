import Foundation
import SQLite3

/// Lightweight read-only SQLite3 wrapper over the bundled `vocab.sqlite` database.
/// Uses < 1 MB RAM so it runs safely inside iOS WidgetKit extensions (30 MB hard limit).
final class VocabDatabase: @unchecked Sendable {
    static let shared = VocabDatabase()

    private var db: OpaquePointer?
    private let lock = NSLock()

    private init() {
        openDatabase()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private func openDatabase() {
        guard let url = Bundle.main.url(forResource: "vocab", withExtension: "sqlite") else {
            return
        }
        var handle: OpaquePointer?
        if sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK {
            db = handle
        }
    }

    // MARK: - Built-in Decks

    func fetchBuiltInDecks() -> [VocabDeck] {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return [] }

        let sql = """
        SELECT id, name, subtitle, cefr, language, icon, accent_hex, sort_order, word_count
        FROM decks
        ORDER BY sort_order ASC
        """
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }

        var results: [VocabDeck] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            results.append(VocabDeck(
                id: columnText(stmt, 0),
                name: columnText(stmt, 1),
                subtitle: columnText(stmt, 2),
                cefr: columnText(stmt, 3),
                language: columnText(stmt, 4),
                icon: columnText(stmt, 5),
                accentHex: columnText(stmt, 6),
                sortOrder: Int(sqlite3_column_int(stmt, 7)),
                wordCount: Int(sqlite3_column_int(stmt, 8)),
                isCustom: false
            ))
        }
        return results
    }

    // MARK: - Word Queries

    func wordCount(inDeck deckId: String) -> Int {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return 0 }

        let sql = (deckId == "all")
            ? "SELECT COUNT(*) FROM words"
            : "SELECT COUNT(*) FROM words WHERE deck_id = ?"
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
        if deckId != "all" {
            bindText(stmt, 1, deckId)
        }
        if sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int(stmt, 0))
        }
        return 0
    }

    func fetchWord(byId id: Int) -> VocabWord? {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return nil }

        let sql = "\(Self.selectWordColumns) FROM words WHERE id = ? LIMIT 1"
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
        sqlite3_bind_int(stmt, 1, Int32(id))
        if sqlite3_step(stmt) == SQLITE_ROW {
            return readWord(stmt)
        }
        return nil
    }

    /// Deterministic indexed lookup for WidgetKit timeline entries without loading the whole deck into RAM.
    func fetchWord(inDeck deckId: String, atIndex index: Int) -> VocabWord? {
        let total = wordCount(inDeck: deckId)
        guard total > 0 else { return nil }
        let safeOffset = ((index % total) + total) % total

        lock.lock()
        defer { lock.unlock() }
        guard let db else { return nil }

        let sql: String
        if deckId == "all" {
            sql = "\(Self.selectWordColumns) FROM words ORDER BY rank_in_deck ASC, id ASC LIMIT 1 OFFSET ?"
        } else {
            sql = "\(Self.selectWordColumns) FROM words WHERE deck_id = ? ORDER BY rank_in_deck ASC LIMIT 1 OFFSET ?"
        }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }

        if deckId == "all" {
            sqlite3_bind_int(stmt, 1, Int32(safeOffset))
        } else {
            bindText(stmt, 1, deckId)
            sqlite3_bind_int(stmt, 2, Int32(safeOffset))
        }
        if sqlite3_step(stmt) == SQLITE_ROW {
            return readWord(stmt)
        }
        return nil
    }

    func fetchWords(inDeck deckId: String, limit: Int = 80, offset: Int = 0) -> [VocabWord] {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return [] }

        let sql: String
        if deckId == "all" {
            sql = "\(Self.selectWordColumns) FROM words ORDER BY rank_in_deck ASC, id ASC LIMIT ? OFFSET ?"
        } else {
            sql = "\(Self.selectWordColumns) FROM words WHERE deck_id = ? ORDER BY rank_in_deck ASC LIMIT ? OFFSET ?"
        }
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }

        if deckId == "all" {
            sqlite3_bind_int(stmt, 1, Int32(limit))
            sqlite3_bind_int(stmt, 2, Int32(offset))
        } else {
            bindText(stmt, 1, deckId)
            sqlite3_bind_int(stmt, 2, Int32(limit))
            sqlite3_bind_int(stmt, 3, Int32(offset))
        }

        var results: [VocabWord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            results.append(readWord(stmt))
        }
        return results
    }

    func fetchRandomWords(inDeck deckId: String, count: Int, excludingId: Int? = nil) -> [VocabWord] {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return [] }

        var clauses: [String] = []
        if deckId != "all" {
            clauses.append("deck_id = ?")
        }
        if excludingId != nil {
            clauses.append("id != ?")
        }
        let whereClause = clauses.isEmpty ? "" : "WHERE " + clauses.joined(separator: " AND ")
        let sql = "\(Self.selectWordColumns) FROM words \(whereClause) ORDER BY RANDOM() LIMIT ?"

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }

        var bindIdx: Int32 = 1
        if deckId != "all" {
            bindText(stmt, bindIdx, deckId)
            bindIdx += 1
        }
        if let excludingId {
            sqlite3_bind_int(stmt, bindIdx, Int32(excludingId))
            bindIdx += 1
        }
        sqlite3_bind_int(stmt, bindIdx, Int32(count))

        var results: [VocabWord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            results.append(readWord(stmt))
        }
        return results
    }

    func searchWords(query: String, deckId: String? = nil, limit: Int = 60) -> [VocabWord] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        lock.lock()
        defer { lock.unlock() }
        guard let db else { return [] }

        let pattern = "%\(trimmed)%"
        let prefix = "\(trimmed)%"
        let sql: String
        if let deckId, deckId != "all" {
            sql = """
            \(Self.selectWordColumns) FROM words
            WHERE deck_id = ? AND (LOWER(word) LIKE LOWER(?) OR short_meaning LIKE ? OR phonetic LIKE ?)
            ORDER BY CASE WHEN LOWER(word) LIKE LOWER(?) THEN 0 ELSE 1 END, rank_in_deck ASC
            LIMIT ?
            """
        } else {
            sql = """
            \(Self.selectWordColumns) FROM words
            WHERE LOWER(word) LIKE LOWER(?) OR short_meaning LIKE ? OR phonetic LIKE ?
            ORDER BY CASE WHEN LOWER(word) LIKE LOWER(?) THEN 0 ELSE 1 END, rank_in_deck ASC
            LIMIT ?
            """
        }

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }

        var idx: Int32 = 1
        if let deckId, deckId != "all" {
            bindText(stmt, idx, deckId)
            idx += 1
        }
        bindText(stmt, idx, pattern); idx += 1
        bindText(stmt, idx, pattern); idx += 1
        bindText(stmt, idx, pattern); idx += 1
        bindText(stmt, idx, prefix); idx += 1
        sqlite3_bind_int(stmt, idx, Int32(limit))

        var results: [VocabWord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            results.append(readWord(stmt))
        }
        return results
    }

    func fetchWordsWithExamples(deckId: String? = nil, limit: Int = 40) -> [VocabWord] {
        lock.lock()
        defer { lock.unlock() }
        guard let db else { return [] }

        let sql: String
        if let deckId, deckId != "all" {
            sql = """
            \(Self.selectWordColumns) FROM words
            WHERE deck_id = ? AND language = 'en' AND example_en != ''
            ORDER BY RANDOM()
            LIMIT ?
            """
        } else {
            sql = """
            \(Self.selectWordColumns) FROM words
            WHERE language = 'en' AND example_en != ''
            ORDER BY RANDOM()
            LIMIT ?
            """
        }

        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }

        if let deckId, deckId != "all" {
            bindText(stmt, 1, deckId)
            sqlite3_bind_int(stmt, 2, Int32(limit))
        } else {
            sqlite3_bind_int(stmt, 1, Int32(limit))
        }

        var results: [VocabWord] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            results.append(readWord(stmt))
        }
        return results
    }

    func fetchWord(exactLower word: String) -> VocabWord? {
        let cleaned = word
            .lowercased()
            .trimmingCharacters(in: CharacterSet.letters.inverted)
        guard cleaned.count >= 2 else { return nil }

        lock.lock()
        defer { lock.unlock() }
        guard let db else { return nil }

        let sql = "\(Self.selectWordColumns) FROM words WHERE LOWER(word) = ? LIMIT 1"
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
        bindText(stmt, 1, cleaned)
        if sqlite3_step(stmt) == SQLITE_ROW {
            return readWord(stmt)
        }
        return nil
    }

    // MARK: - Helpers

    private static let selectWordColumns = """
    SELECT id, deck_id, rank_in_deck, word, phonetic, romaji, pos,
           short_meaning, full_meaning, english_def, example_en, example_zh,
           synonyms, word_forms, tags, language
    """

    private func readWord(_ stmt: OpaquePointer?) -> VocabWord {
        VocabWord(
            id: Int(sqlite3_column_int(stmt, 0)),
            deckId: columnText(stmt, 1),
            rankInDeck: Int(sqlite3_column_int(stmt, 2)),
            word: columnText(stmt, 3),
            phonetic: columnText(stmt, 4),
            romaji: columnText(stmt, 5),
            pos: columnText(stmt, 6),
            shortMeaning: columnText(stmt, 7),
            fullMeaning: columnText(stmt, 8),
            englishDef: columnText(stmt, 9),
            exampleEn: columnText(stmt, 10),
            exampleZh: columnText(stmt, 11),
            synonyms: columnText(stmt, 12),
            wordForms: columnText(stmt, 13),
            tags: columnText(stmt, 14),
            language: columnText(stmt, 15)
        )
    }

    private func columnText(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let cString = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: cString)
    }

    private func bindText(_ stmt: OpaquePointer?, _ index: Int32, _ value: String) {
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, index, value, -1, transient)
    }
}
