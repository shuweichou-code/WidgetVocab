import Foundation
import SwiftUI

// MARK: - Epop-Style Mistake Notebook Models

enum MistakeCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case vocabCloze
    case grammar
    case listening
    case quiz

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vocabCloze: return "語境填空"
        case .grammar: return "文法排卡"
        case .listening: return "聽力訓練"
        case .quiz: return "單字測驗"
        }
    }

    var icon: String {
        switch self {
        case .vocabCloze: return "text.insert"
        case .grammar: return "rectangle.3.offgrid.fill"
        case .listening: return "ear.and.waveform"
        case .quiz: return "checkmark.square.fill"
        }
    }

    var tintHex: String {
        switch self {
        case .vocabCloze: return "#EA580C"
        case .grammar: return "#7C3AED"
        case .listening: return "#0284C7"
        case .quiz: return "#2563EB"
        }
    }
}

struct MistakeRecord: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var category: MistakeCategory
    var prompt: String
    var promptZh: String
    var correctAnswer: String
    var lastWrongAnswer: String
    var explanationZh: String
    var wordId: Int?
    var mistakeCount: Int
    var lastMissedAt: Date
    var isResolved: Bool
}

// MARK: - Epop-Style CEFR 10-Level Vocabulary Indicator

struct CEFRVocabLevel: Sendable {
    let levelNumber: Int      // 1...10
    let cefrCode: String      // A1-, A1+, A2-, A2+, B1-, B1+, B2-, B2+, C1, C2
    let title: String
    let canDoDescription: String
    let minWords: Int
    let nextMilestone: Int
    let companionEmoji: String
    let companionTitle: String
    let accentHex: String

    static func evaluate(estimatedWords: Int) -> CEFRVocabLevel {
        let clamped = max(0, estimatedWords)
        for tier in allTiers.reversed() {
            if clamped >= tier.minWords {
                return tier
            }
        }
        return allTiers[0]
    }

    static let allTiers: [CEFRVocabLevel] = [
        CEFRVocabLevel(levelNumber: 1, cefrCode: "A1-", title: "萌芽起步", canDoDescription: "能辨識基本日常單字、打招呼與簡單標示。", minWords: 0, nextMilestone: 800, companionEmoji: "🌱", companionTitle: "小芽學徒", accentHex: "#16A34A"),
        CEFRVocabLevel(levelNumber: 2, cefrCode: "A1+", title: "入門基礎", canDoDescription: "能看懂簡短訊息、進行旅遊點餐與基本自我介紹。", minWords: 800, nextMilestone: 1600, companionEmoji: "🐣", companionTitle: "破殼旅人", accentHex: "#22C55E"),
        CEFRVocabLevel(levelNumber: 3, cefrCode: "A2-", title: "生活初階", canDoDescription: "能應對機場通關、飯店入住與購物詢問。", minWords: 1600, nextMilestone: 2600, companionEmoji: "🦊", companionTitle: "靈巧小狐", accentHex: "#D97706"),
        CEFRVocabLevel(levelNumber: 4, cefrCode: "A2+", title: "日常溝通", canDoDescription: "能描述日常計畫、興趣喜好與基本旅遊經驗。", minWords: 2600, nextMilestone: 3800, companionEmoji: "🦉", companionTitle: "夜讀貓頭鷹", accentHex: "#EA580C"),
        CEFRVocabLevel(levelNumber: 5, cefrCode: "B1-", title: "實用進階", canDoDescription: "能看懂多數美劇日常對白，並清楚表達個人觀點。", minWords: 3800, nextMilestone: 5000, companionEmoji: "🧭", companionTitle: "語感領航員", accentHex: "#2563EB"),
        CEFRVocabLevel(levelNumber: 6, cefrCode: "B1+", title: "流暢交流", canDoDescription: "能應付多益商務情境、出國自由行與職場書信。", minWords: 5000, nextMilestone: 6500, companionEmoji: "🚀", companionTitle: "流利探索者", accentHex: "#3B82F6"),
        CEFRVocabLevel(levelNumber: 7, cefrCode: "B2-", title: "職場專業", canDoDescription: "能參與全英文團隊會議、簡報提案與閱讀英文新聞。", minWords: 6500, nextMilestone: 8000, companionEmoji: "🦁", companionTitle: "商務演說家", accentHex: "#7C3AED"),
        CEFRVocabLevel(levelNumber: 8, cefrCode: "B2+", title: "高階實戰", canDoDescription: "能自然運用道地片語與細膩語氣進行深度討論。", minWords: 8000, nextMilestone: 10000, companionEmoji: "🦅", companionTitle: "詞彙獵鷹", accentHex: "#9333EA"),
        CEFRVocabLevel(levelNumber: 9, cefrCode: "C1", title: "學術精熟", canDoDescription: "能輕鬆閱讀托福／雅思長文、評論專欄與專業報告。", minWords: 10000, nextMilestone: 12500, companionEmoji: "👑", companionTitle: "語文大師", accentHex: "#DB2777"),
        CEFRVocabLevel(levelNumber: 10, cefrCode: "C2", title: "近母語精通", canDoDescription: "掌握 GRE 級抽象詞彙與文學修辭，表達精準自如。", minWords: 12500, nextMilestone: 15000, companionEmoji: "✨", companionTitle: "傳奇詞王", accentHex: "#0F766E"),
    ]
}

// MARK: - Skill Area Enum for XP Tracking

enum StudySkillArea: String, Codable, Sendable {
    case vocab
    case grammar
    case listening
    case speaking
}
