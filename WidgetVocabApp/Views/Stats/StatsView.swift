import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let level = appState.currentCEFRLevel
        let vocabCount = appState.effectiveEstimatedVocab
        let levelProgress = min(1.0, max(0.0, Double(vocabCount - level.minWords) / Double(max(1, level.nextMilestone - level.minWords))))

        NavigationStack {
            List {
                // Epop-style CEFR 10-Level Vocabulary Indicator Card
                Section("CEFR 詞彙等級與夥伴") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            Text(level.companionEmoji)
                                .font(.system(size: 46))
                                .frame(width: 66, height: 66)
                                .background(Color(hex: level.accentHex).opacity(0.14), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text("Lv.\(level.levelNumber) / 10")
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color(hex: level.accentHex).opacity(0.16), in: Capsule())
                                        .foregroundStyle(Color(hex: level.accentHex))
                                    Text("CEFR \(level.cefrCode)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.secondary)
                                }
                                Text("\(level.title) · \(level.companionTitle)")
                                    .font(.headline)
                                Text("預估詞彙量：\(vocabCount.formatted()) 字")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color(hex: level.accentHex))
                            }
                        }

                        Text(level.canDoDescription)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        VStack(alignment: .leading, spacing: 4) {
                            ProgressView(value: levelProgress)
                                .tint(Color(hex: level.accentHex))
                            HStack {
                                Text("累計 \(appState.stats.totalXP) XP")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("下一階段目標：\(level.nextMilestone.formatted()) 字")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        NavigationLink {
                            PlacementTestView().environmentObject(appState)
                        } label: {
                            Label(
                                appState.stats.placementCompleted ? "重新進行 20 題程度診斷" : "開始 20 題程度診斷測出精準等級",
                                systemImage: "sparkles"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color(hex: level.accentHex).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(Color(hex: level.accentHex))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 6)
                }

                // Summary cards
                Section("學習總覽") {
                    HStack(spacing: 10) {
                        statTile(value: "\(appState.stats.currentStreak)", label: "連續天數", icon: "flame.fill", color: .orange)
                        statTile(value: "\(appState.totalMasteredCount)", label: "已掌握", icon: "checkmark.seal.fill", color: .green)
                        statTile(value: "\(appState.unresolvedMistakes.count)", label: "待修錯題", icon: "book.pages.fill", color: .red)
                        statTile(value: "\(appState.stats.totalXP)", label: "總經驗XP", icon: "star.fill", color: .purple)
                    }
                    .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                    .listRowBackground(Color.clear)
                }

                // 4-Skill XP Breakdown (Epop 四大能力分佈)
                Section("四大能力成長（XP 分佈）") {
                    skillRow(title: "詞彙與填空", icon: "text.insert", xp: appState.stats.vocabXP, color: Color(hex: "#EA580C"))
                    skillRow(title: "文法與句型", icon: "rectangle.3.offgrid.fill", xp: appState.stats.grammarXP, color: Color(hex: "#7C3AED"))
                    skillRow(title: "聽力與連音", icon: "ear.and.waveform", xp: appState.stats.listeningXP, color: Color(hex: "#0284C7"))
                    skillRow(title: "口說與對話", icon: "mic.fill", xp: appState.stats.speakingXP, color: Color(hex: "#0F766E"))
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

                    Picker("英文發音口音（支援多益三口音）", selection: Binding(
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

                    NavigationLink {
                        AISettingsView()
                    } label: {
                        HStack {
                            Label("免費 AI 助教設定（Gemini 等）", systemImage: "sparkles")
                            Spacer()
                            Text(AITutorService.shared.isConfigured ? "已連線" : "免費設定")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AITutorService.shared.isConfigured ? .green : Color(hex: "#B45309"))
                        }
                    }

                    NavigationLink {
                        WidgetStudioView()
                            .environmentObject(appState)
                    } label: {
                        Label("鎖定畫面＆主畫面小工具預覽與教學", systemImage: "rectangle.3.group.fill")
                    }
                }

                Section("關於 WidgetVocab 詞瞥") {
                    LabeledContent("版本", value: "v1.3.0（含開車通勤方案 A＋免費 AI）")
                    LabeledContent("內建詞彙與片語", value: "14,796 筆（100% 離線）")
                    LabeledContent("收費與廣告", value: "免費・零廣告・零追蹤")
                }
            }
            .navigationTitle("學習進度")
        }
    }

    private func skillRow(title: String, icon: String, xp: Int, color: Color) -> some View {
        let maxXP = max(100, appState.stats.vocabXP, appState.stats.grammarXP, appState.stats.listeningXP, appState.stats.speakingXP)
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(color)
                Spacer()
                Text("\(xp) XP")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(xp), total: Double(maxXP))
                .tint(color)
        }
        .padding(.vertical, 2)
    }

    private func statTile(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
