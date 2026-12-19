import AppIntents
import SwiftUI
import WidgetKit

struct VocabWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VocabTimelineEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inlineLockScreenView
            case .accessoryCircular:
                circularLockScreenView
            case .accessoryRectangular:
                rectangularLockScreenView
            case .systemSmall:
                smallHomeScreenView
            case .systemMedium:
                mediumHomeScreenView
            case .systemLarge:
                largeHomeScreenView
            default:
                mediumHomeScreenView
            }
        }
        .widgetURL(entry.word.deepLinkURL)
    }

    private var displayedWord: String {
        entry.word.formattedWord(style: entry.casing)
    }

    // MARK: - Lock Screen: Inline (above clock)

    private var inlineLockScreenView: some View {
        ViewThatFits(in: .horizontal) {
            Text("\(displayedWord) · \(entry.word.shortMeaning)")
            Text("\(displayedWord) \(entry.word.shortMeaning)")
            Text(displayedWord)
        }
    }

    // MARK: - Lock Screen: Circular

    private var circularLockScreenView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Text(entry.deckBadge)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .opacity(0.75)
                Text(displayedWord)
                    .font(.system(size: 12, weight: .bold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .padding(.horizontal, 4)
            }
        }
    }

    // MARK: - Lock Screen: Rectangular (Signature Lock Screen Card)

    private var rectangularLockScreenView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(displayedWord)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if entry.showPhonetic && !entry.word.shortPhonetic.isEmpty {
                    Text(entry.word.shortPhonetic)
                        .font(.system(size: 11, weight: .regular))
                        .opacity(0.78)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            Text(entry.word.shortMeaning)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .opacity(0.92)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Home Screen: Small

    private var smallHomeScreenView: some View {
        let theme = entry.theme
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.deckBadge)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.accentColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(theme.badgeBackground, in: Capsule())

                Spacer()

                Button(intent: NextWordWidgetIntent(deckId: entry.deckId, slot: entry.slotIndex)) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: 24, height: 24)
                        .background(theme.primaryText.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 2)

            Text(displayedWord)
                .font(.system(size: 21, weight: .bold, design: .serif))
                .foregroundStyle(theme.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.65)

            if entry.showPhonetic && !entry.word.shortPhonetic.isEmpty {
                Text(entry.word.displayPhonetic)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(entry.word.shortMeaning)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(theme.primaryText.opacity(0.88))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Home Screen: Medium

    private var mediumHomeScreenView: some View {
        let theme = entry.theme
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(entry.deckBadge)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(theme.badgeBackground, in: Capsule())

                if !entry.word.pos.isEmpty {
                    Text(entry.word.pos)
                        .font(.system(size: 11, weight: .semibold, design: .serif))
                        .italic()
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Button(intent: MarkWordKnownWidgetIntent(wordId: entry.word.id, deckId: entry.deckId, slot: entry.slotIndex)) {
                    Label("已學會", systemImage: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.badgeBackground, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(intent: NextWordWidgetIntent(deckId: entry.deckId, slot: entry.slotIndex)) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                        .frame(width: 24, height: 24)
                        .background(theme.primaryText.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(displayedWord)
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .foregroundStyle(theme.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)

                if entry.showPhonetic && !entry.word.shortPhonetic.isEmpty {
                    Text(entry.word.displayPhonetic)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(theme.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }

            Text(entry.word.shortMeaning)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.primaryText.opacity(0.92))
                .lineLimit(2)

            if !entry.word.exampleEn.isEmpty {
                Text(entry.word.exampleEn)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
            } else if !entry.word.englishDef.isEmpty {
                Text(entry.word.englishDef)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Home Screen: Large

    private var largeHomeScreenView: some View {
        let theme = entry.theme
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.deckBadge)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(theme.badgeBackground, in: Capsule())

                if !entry.word.pos.isEmpty {
                    Text(entry.word.pos)
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .italic()
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Text("詞瞥")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(theme.secondaryText.opacity(0.7))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(displayedWord)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundStyle(theme.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if entry.showPhonetic && !entry.word.shortPhonetic.isEmpty {
                    Text(entry.word.displayPhonetic)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(theme.secondaryText)
                }
            }

            Text(entry.word.fullMeaning)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(theme.primaryText.opacity(0.94))
                .lineLimit(3)

            if !entry.word.exampleEn.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.word.exampleEn)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(theme.primaryText.opacity(0.85))
                        .lineLimit(3)
                    if !entry.word.exampleZh.isEmpty {
                        Text(entry.word.exampleZh)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(2)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.primaryText.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else if !entry.word.englishDef.isEmpty {
                Text(entry.word.englishDef)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(3)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.primaryText.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Spacer(minLength: 4)

            HStack(spacing: 10) {
                Button(intent: MarkWordKnownWidgetIntent(wordId: entry.word.id, deckId: entry.deckId, slot: entry.slotIndex)) {
                    Label("已學會", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(theme.badgeBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                Button(intent: NextWordWidgetIntent(deckId: entry.deckId, slot: entry.slotIndex)) {
                    Label("下一個字", systemImage: "arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(theme.primaryText.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct VocabWidget: Widget {
    let kind: String = "VocabWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: VocabWidgetConfigIntent.self,
            provider: VocabTimelineProvider()
        ) { entry in
            VocabWidgetBackgroundWrapper(entry: entry)
        }
        .configurationDisplayName("每日單字卡")
        .description("在鎖定畫面與主畫面輪播英文或日文單字、音標與中文釋義。支援多顆小工具顯示不同單字。")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
            .systemSmall,
            .systemMedium,
            .systemLarge
        ])
    }
}

private struct VocabWidgetBackgroundWrapper: View {
    @Environment(\.widgetFamily) private var family
    let entry: VocabTimelineEntry

    var body: some View {
        let isLockScreen = (family == .accessoryRectangular || family == .accessoryInline || family == .accessoryCircular)
        VocabWidgetEntryView(entry: entry)
            .containerBackground(for: .widget) {
                if isLockScreen {
                    Color.clear
                } else {
                    LinearGradient(
                        colors: entry.theme.backgroundColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
    }
}
