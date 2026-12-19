import Foundation
import SwiftUI

// MARK: - Core Vocabulary Models

struct VocabDeck: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var name: String
    var subtitle: String
    var cefr: String
    var language: String // "en" or "ja"
    var icon: String
    var accentHex: String
    var sortOrder: Int
    var wordCount: Int
    var isCustom: Bool

    var accentColor: Color {
        Color(hex: accentHex)
    }
}

struct VocabWord: Identifiable, Codable, Hashable, Sendable {
    /// Built-in words use positive SQLite IDs (`1...N`), custom words use negative IDs (`-1`, `-2`, ...).
    let id: Int
    var deckId: String
    var rankInDeck: Int
    var word: String
    var phonetic: String      // IPA for English, Hiragana reading for Japanese
    var romaji: String        // Romaji for Japanese, empty for English
    var pos: String           // Part of speech
    var shortMeaning: String  // Concise zh-TW meaning for widgets & lists
    var fullMeaning: String   // Detailed zh-TW senses
    var englishDef: String    // English-to-English definition
    var exampleEn: String     // Example sentence (EN or JP)
    var exampleZh: String     // Traditional Chinese translation of example
    var synonyms: String      // Comma-separated synonyms
    var wordForms: String     // Inflections / forms
    var tags: String          // Exam / level tags
    var language: String      // "en" or "ja"

    var isJapanese: Bool { language == "ja" }

    var displayPhonetic: String {
        if isJapanese {
            if !phonetic.isEmpty && !romaji.isEmpty {
                return "\(phonetic) · \(romaji)"
            }
            return phonetic
        }
        return phonetic
    }

    var shortPhonetic: String {
        phonetic
    }

    var synonymList: [String] {
        synonyms
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var tagList: [String] {
        tags
            .components(separatedBy: "・")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var deepLinkURL: URL {
        URL(string: "\(AppConfig.urlScheme)://word/\(id)")!
    }

    func formattedWord(style: WordCasingStyle) -> String {
        guard !isJapanese else { return word }
        switch style {
        case .natural:
            return word
        case .capitalized:
            return word.prefix(1).uppercased() + word.dropFirst()
        case .uppercase:
            return word.uppercased()
        }
    }

    static let previewSample = VocabWord(
        id: 1,
        deckId: "c1",
        rankInDeck: 1,
        word: "serendipity",
        phonetic: "/ˌserənˈdɪpəti/",
        romaji: "",
        pos: "n.",
        shortMeaning: "意外發現珍奇事物的運氣；機緣巧合",
        fullMeaning: "n. 意外發現珍奇事物的運氣；機緣巧合",
        englishDef: "the occurrence of finding valuable or agreeable things not sought for",
        exampleEn: "Finding that hidden café in Kyoto was pure serendipity.",
        exampleZh: "在京都偶然發現那間隱藏版咖啡廳，真是意外的美好驚喜。",
        synonyms: "chance, fortune, luck",
        wordForms: "",
        tags: "GRE ・ 高頻精選",
        language: "en"
    )
}

// MARK: - Spaced Repetition (SM-2) Progress

struct WordProgress: Codable, Hashable, Sendable {
    var wordId: Int
    var repetitions: Int = 0
    var easeFactor: Double = 2.5
    var intervalDays: Int = 0
    var dueAt: Date = .distantPast
    var lapseCount: Int = 0
    var lastReviewedAt: Date? = nil
    var isMastered: Bool = false
    var isBookmarked: Bool = false
    var pronunciationCorrectCount: Int = 0
}

// MARK: - Custom Deck Storage Model

struct CustomDeckRecord: Identifiable, Codable, Hashable, Sendable {
    var id: String // e.g., "custom_<uuid>"
    var name: String
    var subtitle: String
    var language: String // "en" or "ja"
    var accentHex: String
    var createdAt: Date
    var words: [VocabWord]

    func toVocabDeck(sortOrder: Int) -> VocabDeck {
        VocabDeck(
            id: id,
            name: name,
            subtitle: subtitle.isEmpty ? "自訂單字卡組" : subtitle,
            cefr: "自訂",
            language: language,
            icon: "folder.fill",
            accentHex: accentHex,
            sortOrder: sortOrder,
            wordCount: words.count,
            isCustom: true
        )
    }
}

// MARK: - Daily Stats & Settings

struct DailyStudyStats: Codable, Hashable, Sendable {
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var lastStudyDayKey: String = ""
    var reviewedToday: Int = 0
    var dailyGoal: Int = 15
    var totalReviews: Int = 0
    var quizCorrectTotal: Int = 0
    var quizAttemptTotal: Int = 0
    var pronunciationStreak: Int = 0
    var pronunciationBestStreak: Int = 0

    // Epop-style gamification & CEFR vocabulary level tracking
    var totalXP: Int = 0
    var vocabXP: Int = 0
    var grammarXP: Int = 0
    var listeningXP: Int = 0
    var speakingXP: Int = 0
    var estimatedVocabSize: Int = 2200
    var placementCompleted: Bool = false
    var placementRecommendedDeckId: String = "b1"

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        currentStreak = try c.decodeIfPresent(Int.self, forKey: .currentStreak) ?? 0
        longestStreak = try c.decodeIfPresent(Int.self, forKey: .longestStreak) ?? 0
        lastStudyDayKey = try c.decodeIfPresent(String.self, forKey: .lastStudyDayKey) ?? ""
        reviewedToday = try c.decodeIfPresent(Int.self, forKey: .reviewedToday) ?? 0
        dailyGoal = try c.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? 15
        totalReviews = try c.decodeIfPresent(Int.self, forKey: .totalReviews) ?? 0
        quizCorrectTotal = try c.decodeIfPresent(Int.self, forKey: .quizCorrectTotal) ?? 0
        quizAttemptTotal = try c.decodeIfPresent(Int.self, forKey: .quizAttemptTotal) ?? 0
        pronunciationStreak = try c.decodeIfPresent(Int.self, forKey: .pronunciationStreak) ?? 0
        pronunciationBestStreak = try c.decodeIfPresent(Int.self, forKey: .pronunciationBestStreak) ?? 0
        totalXP = try c.decodeIfPresent(Int.self, forKey: .totalXP) ?? 0
        vocabXP = try c.decodeIfPresent(Int.self, forKey: .vocabXP) ?? 0
        grammarXP = try c.decodeIfPresent(Int.self, forKey: .grammarXP) ?? 0
        listeningXP = try c.decodeIfPresent(Int.self, forKey: .listeningXP) ?? 0
        speakingXP = try c.decodeIfPresent(Int.self, forKey: .speakingXP) ?? 0
        estimatedVocabSize = try c.decodeIfPresent(Int.self, forKey: .estimatedVocabSize) ?? 2200
        placementCompleted = try c.decodeIfPresent(Bool.self, forKey: .placementCompleted) ?? false
        placementRecommendedDeckId = try c.decodeIfPresent(String.self, forKey: .placementRecommendedDeckId) ?? "b1"
    }
}

enum SpeechAccent: String, CaseIterable, Codable, Identifiable, Sendable {
    case us = "en-US"
    case uk = "en-GB"
    case au = "en-AU"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .us: return "美式 (US)"
        case .uk: return "英式 (UK)"
        case .au: return "澳式 (AU)"
        }
    }
}

enum WordCasingStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case natural
    case capitalized
    case uppercase

    var id: String { rawValue }
    var label: String {
        switch self {
        case .natural: return "原始大小寫（推薦）"
        case .capitalized: return "首字大寫"
        case .uppercase: return "全部大寫"
        }
    }
}

enum WidgetThemeStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case paper
    case midnight
    case sage
    case ocean
    case espresso

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .paper: return "暖紙白"
        case .midnight: return "極夜黑"
        case .sage: return "森林綠"
        case .ocean: return "深海藍"
        case .espresso: return "焦糖咖"
        }
    }

    var backgroundColors: [Color] {
        switch self {
        case .paper:
            return [Color(hex: "#FAF7F2"), Color(hex: "#F1EAE0")]
        case .midnight:
            return [Color(hex: "#141824"), Color(hex: "#1E2538")]
        case .sage:
            return [Color(hex: "#19322B"), Color(hex: "#254A3F")]
        case .ocean:
            return [Color(hex: "#0F2942"), Color(hex: "#1A4568")]
        case .espresso:
            return [Color(hex: "#2D211B"), Color(hex: "#463329")]
        }
    }

    var primaryText: Color {
        switch self {
        case .paper: return Color(hex: "#1B1917")
        default: return Color(hex: "#F8FAFC")
        }
    }

    var secondaryText: Color {
        switch self {
        case .paper: return Color(hex: "#57534E")
        default: return Color(hex: "#CBD5E1")
        }
    }

    var accentColor: Color {
        switch self {
        case .paper: return Color(hex: "#B45309")
        case .midnight: return Color(hex: "#60A5FA")
        case .sage: return Color(hex: "#6EE7B7")
        case .ocean: return Color(hex: "#38BDF8")
        case .espresso: return Color(hex: "#FBBF24")
        }
    }

    var badgeBackground: Color {
        accentColor.opacity(self == .paper ? 0.14 : 0.22)
    }
}

enum WidgetRefreshInterval: Int, CaseIterable, Codable, Identifiable, Sendable {
    case minutes15 = 15
    case minutes30 = 30
    case hourly = 60
    case every2Hours = 120
    case daily = 1440

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .minutes15: return "每 15 分鐘"
        case .minutes30: return "每 30 分鐘"
        case .hourly: return "每 1 小時"
        case .every2Hours: return "每 2 小時"
        case .daily: return "每日一字"
        }
    }
}

// MARK: - Color Hex Utility

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (37, 99, 235)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}
