import Foundation
import WidgetKit

struct VocabTimelineEntry: TimelineEntry {
    let date: Date
    let word: VocabWord
    let deckId: String
    let deckBadge: String
    let slotIndex: Int
    let theme: WidgetThemeStyle
    let casing: WordCasingStyle
    let showPhonetic: Bool
}

struct VocabTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = VocabTimelineEntry
    typealias Intent = VocabWidgetConfigIntent

    func placeholder(in context: Context) -> VocabTimelineEntry {
        VocabTimelineEntry(
            date: Date(),
            word: .previewSample,
            deckId: "c1",
            deckBadge: "C1",
            slotIndex: 1,
            theme: .paper,
            casing: .natural,
            showPhonetic: true
        )
    }

    func snapshot(for configuration: VocabWidgetConfigIntent, in context: Context) async -> VocabTimelineEntry {
        makeEntry(for: Date(), configuration: configuration)
    }

    func timeline(for configuration: VocabWidgetConfigIntent, in context: Context) async -> Timeline<VocabTimelineEntry> {
        let now = Date()
        let intervalMinutes = max(15, configuration.refreshInterval.minutes)
        let intervalSeconds = TimeInterval(intervalMinutes * 60)

        // Generate up to 12 future timeline entries so iOS rotates words smoothly throughout the day
        // without needing background wakeups.
        let entryCount = (intervalMinutes >= 1440) ? 3 : 12
        var entries: [VocabTimelineEntry] = []

        // Align first future tick cleanly to interval boundaries
        let currentBucket = Int(now.timeIntervalSince1970 / intervalSeconds)
        entries.append(makeEntry(for: now, bucket: currentBucket, configuration: configuration))

        for step in 1..<entryCount {
            let nextBucket = currentBucket + step
            let tickDate = Date(timeIntervalSince1970: TimeInterval(nextBucket) * intervalSeconds)
            entries.append(makeEntry(for: tickDate, bucket: nextBucket, configuration: configuration))
        }

        return Timeline(entries: entries, policy: .atEnd)
    }

    private func makeEntry(
        for date: Date,
        bucket: Int? = nil,
        configuration: VocabWidgetConfigIntent
    ) -> VocabTimelineEntry {
        let deckId = configuration.deck?.id ?? SharedStore.shared.activeDeckId
        let badge = configuration.deck?.badge ?? deckBadge(for: deckId)
        let slotIndex = configuration.slot.slotIndex
        let intervalSeconds = TimeInterval(max(15, configuration.refreshInterval.minutes) * 60)
        let timeSlot = bucket ?? Int(date.timeIntervalSince1970 / intervalSeconds)

        let word = SharedStore.shared.wordForWidget(
            deckId: deckId,
            timeSlot: timeSlot,
            widgetSlot: slotIndex
        )

        return VocabTimelineEntry(
            date: date,
            word: word,
            deckId: deckId,
            deckBadge: badge,
            slotIndex: slotIndex,
            theme: configuration.theme.style,
            casing: configuration.casing.style,
            showPhonetic: configuration.showPhonetic
        )
    }

    private func deckBadge(for deckId: String) -> String {
        switch deckId {
        case "a1": return "A1"
        case "a2": return "A2"
        case "b1": return "B1"
        case "b2": return "B2"
        case "c1": return "C1"
        case "c2": return "C2"
        case "jp": return "JLPT"
        case "phrases": return "片語"
        case "saved": return "收藏"
        case "all": return "混排"
        default: return "自訂"
        }
    }
}
