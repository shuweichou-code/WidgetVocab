import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                // Summary cards
                Section("學習總覽") {
                    HStack(spacing: 12) {
                        statTile(value: "\(appState.stats.currentStreak)", label: "連續天數", icon: "flame.fill", color: .orange)
                        statTile(value: "\(appState.totalMasteredCount)", label: "已掌握字數", icon: "checkmark.seal.fill", color: .green)
                        statTile(value: "\(appState.stats.totalReviews)", label: "累計複習", icon: "rectangle.stack.fill", color: .blue)
                    }
                    .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                    .listRowBackground(Color.clear)
                }

                // Per-level progress
                Section("各級單字掌握進度") {
                    ForEach(appState.builtInDecks) { deck in
                        let mastered = appState.masteredCount(inDeck: deck.id)
                        let ratio = deck.wordCount > 0 ? Double(mastered) / Double(deck.wordCount) : 0
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label(deck.name, systemImage: deck.icon)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(mastered) / \(deck.wordCount)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            ProgressView(value: ratio)
                                .tint(deck.accentColor)
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Study & Speech Settings
                Section("學習與發音設定") {
                    Stepper(
                        "每日學習目標：\(appState.stats.dailyGoal) 字",
                        value: Binding(
                            get: { appState.stats.dailyGoal },
                            set: { appState.updateDailyGoal($0) }
                        ),
                        in: 5...100,
                        step: 5
                    )

                    Picker("英文發音口音", selection: Binding(
                        get: { appState.speechAccent },
                        set: { appState.updateSpeechSettings(accent: $0) }
                    )) {
                        ForEach(SpeechAccent.allCases) { accent in
                            Text(accent.label).tag(accent)
                        }
                    }

                    Toggle("預設慢速朗讀", isOn: Binding(
                        get: { appState.speechSlowMode },
                        set: { appState.updateSpeechSettings(slowMode: $0) }
                    ))
                }

                Section("關於詞瞥 WidgetVocab") {
                    LabeledContent("內建單字總數", value: "14,756 字（100% 離線）")
                    LabeledContent("收費與廣告", value: "免費・零廣告・零追蹤")
                    LabeledContent("記憶演算法", value: "SM-2 間隔重複")
                }
            }
            .navigationTitle("學習進度")
        }
    }

    private func statTile(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
