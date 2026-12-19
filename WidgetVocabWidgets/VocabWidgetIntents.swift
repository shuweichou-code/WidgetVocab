import AppIntents
import Foundation
import WidgetKit

// MARK: - Deck Entity for Widget Configuration

struct DeckOption: AppEntity {
    let id: String
    let name: String
    let badge: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "單字庫"
    static var defaultQuery = DeckOptionQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(badge)")
    }

    static let defaultOption = DeckOption(id: "b1", name: "B1 牛津核心 Oxford 3000", badge: "B1")
}

struct DeckOptionQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [DeckOption] {
        let all = allOptions()
        return identifiers.compactMap { id in all.first(where: { $0.id == id }) }
    }

    func suggestedEntities() async throws -> [DeckOption] {
        allOptions()
    }

    func defaultResult() async -> DeckOption? {
        .defaultOption
    }

    private func allOptions() -> [DeckOption] {
        var options: [DeckOption] = [
            DeckOption(id: "all", name: "全部內建字庫混排", badge: "ALL"),
            DeckOption(id: "saved", name: "我的收藏生字本", badge: "收藏")
        ]

        let builtIn = VocabDatabase.shared.fetchBuiltInDecks()
        options.append(contentsOf: builtIn.map {
            DeckOption(id: $0.id, name: $0.name, badge: $0.cefr)
        })

        let customDecks = SharedStore.shared.loadCustomDecks()
        options.append(contentsOf: customDecks.map {
            DeckOption(id: $0.id, name: $0.name, badge: "自訂・\($0.words.count)字")
        })

        return options
    }
}

// MARK: - AppEnum Options

enum WidgetSlotOption: String, AppEnum {
    case slot1
    case slot2
    case slot3
    case slot4

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "小工具編號"
    static var caseDisplayRepresentations: [WidgetSlotOption: DisplayRepresentation] = [
        .slot1: "第 1 顆（主字卡）",
        .slot2: "第 2 顆（不同單字）",
        .slot3: "第 3 顆（不同單字）",
        .slot4: "第 4 顆（不同單字）"
    ]

    var slotIndex: Int {
        switch self {
        case .slot1: return 1
        case .slot2: return 2
        case .slot3: return 3
        case .slot4: return 4
        }
    }
}

enum RefreshOption: String, AppEnum {
    case minutes15
    case minutes30
    case hourly
    case every2Hours
    case daily

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "輪播頻率"
    static var caseDisplayRepresentations: [RefreshOption: DisplayRepresentation] = [
        .minutes15: "每 15 分鐘換字",
        .minutes30: "每 30 分鐘換字",
        .hourly: "每 1 小時換字",
        .every2Hours: "每 2 小時換字",
        .daily: "每日一字"
    ]

    var minutes: Int {
        switch self {
        case .minutes15: return 15
        case .minutes30: return 30
        case .hourly: return 60
        case .every2Hours: return 120
        case .daily: return 1440
        }
    }
}

enum ThemeOption: String, AppEnum {
    case paper
    case midnight
    case sage
    case ocean
    case espresso

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "主畫面主題"
    static var caseDisplayRepresentations: [ThemeOption: DisplayRepresentation] = [
        .paper: "暖紙白",
        .midnight: "極夜黑",
        .sage: "森林綠",
        .ocean: "深海藍",
        .espresso: "焦糖咖"
    ]

    var style: WidgetThemeStyle {
        WidgetThemeStyle(rawValue: rawValue) ?? .paper
    }
}

enum CasingOption: String, AppEnum {
    case natural
    case capitalized
    case uppercase

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "大小寫格式"
    static var caseDisplayRepresentations: [CasingOption: DisplayRepresentation] = [
        .natural: "原始大小寫（預設）",
        .capitalized: "首字大寫",
        .uppercase: "全部大寫"
    ]

    var style: WordCasingStyle {
        WordCasingStyle(rawValue: rawValue) ?? .natural
    }
}

// MARK: - Widget Configuration Intent

struct VocabWidgetConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "單字小工具設定"
    static var description = IntentDescription("選擇想輪播的單字庫、小工具編號、外觀主題與更新頻率。")

    @Parameter(title: "單字庫")
    var deck: DeckOption?

    @Parameter(title: "小工具編號（多顆時選不同編號）", default: .slot1)
    var slot: WidgetSlotOption

    @Parameter(title: "更新頻率", default: .hourly)
    var refreshInterval: RefreshOption

    @Parameter(title: "主畫面主題", default: .paper)
    var theme: ThemeOption

    @Parameter(title: "英文大小寫", default: .natural)
    var casing: CasingOption

    @Parameter(title: "顯示音標／假名", default: true)
    var showPhonetic: Bool
}

// MARK: - Interactive Home Screen Widget Intents (iOS 17+)

struct NextWordWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "下一個單字"
    static var description = IntentDescription("立即在小工具上切換下一個單字。")

    @Parameter(title: "Deck ID")
    var deckId: String

    @Parameter(title: "Slot")
    var slot: Int

    init() {
        self.deckId = "b1"
        self.slot = 1
    }

    init(deckId: String, slot: Int) {
        self.deckId = deckId
        self.slot = slot
    }

    func perform() async throws -> some IntentResult {
        SharedStore.shared.advanceWidgetOffset(deckId: deckId, slot: slot, by: 1)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct MarkWordKnownWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "標記已學會"
    static var description = IntentDescription("將目前單字標記為已掌握，並切換下一個單字。")

    @Parameter(title: "Word ID")
    var wordId: Int

    @Parameter(title: "Deck ID")
    var deckId: String

    @Parameter(title: "Slot")
    var slot: Int

    init() {
        self.wordId = 1
        self.deckId = "b1"
        self.slot = 1
    }

    init(wordId: Int, deckId: String, slot: Int) {
        self.wordId = wordId
        self.deckId = deckId
        self.slot = slot
    }

    func perform() async throws -> some IntentResult {
        SharedStore.shared.markWordMastered(wordId: wordId, mastered: true)
        SharedStore.shared.recordStudyActivity(count: 1)
        SharedStore.shared.advanceWidgetOffset(deckId: deckId, slot: slot, by: 1)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
