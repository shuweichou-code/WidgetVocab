import SwiftUI

enum QuizMode: String, CaseIterable, Identifiable {
    case wordToMeaning
    case meaningToWord
    case spelling

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wordToMeaning: return "看字選義"
        case .meaningToWord: return "看義選字"
        case .spelling: return "聽音拼字"
        }
    }

    var subtitle: String {
        switch self {
        case .wordToMeaning: return "看到單字，快速選出正確中文意思"
        case .meaningToWord: return "看中文釋義，反推對應的目標單字"
        case .spelling: return "聽發音與提示，親手拼出正確單字"
        }
    }

    var icon: String {
        switch self {
        case .wordToMeaning: return "textformat.abc"
        case .meaningToWord: return "arrow.left.arrow.right"
        case .spelling: return "keyboard.fill"
        }
    }

    var tint: Color {
        switch self {
        case .wordToMeaning: return Color(hex: "#2563EB")
        case .meaningToWord: return Color(hex: "#7C3AED")
        case .spelling: return Color(hex: "#0F766E")
        }
    }
}

struct PracticeHubView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var tutor = AITutorService.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Epop-style Level & XP Companion Header
                    epopLevelBanner

                    // Free AI Free-Form Conversation Hero Card
                    NavigationLink {
                        AIFreeChatHubView().environmentObject(appState)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: "#2563EB"), Color(hex: "#7C3AED")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 54, height: 54)
                                Image(systemName: "sparkles")
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text("AI 自由口說對話")
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(tutor.isConfigured ? tutor.provider.shortBadge : "支援免費設定")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background((tutor.isConfigured ? Color.green : Color(hex: "#2563EB")).opacity(0.16), in: Capsule())
                                        .foregroundStyle(tutor.isConfigured ? .green : Color(hex: "#2563EB"))
                                }
                                Text("任意情境開口隨便聊！AI 即時接話、糾正文法並教你更道地母語說法")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    // 4 Core Epop Interactive Modules (2x2 Grid)
                    Text("Epop 風格四大實戰訓練")
                        .font(.headline)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        NavigationLink {
                            ContextClozeView().environmentObject(appState)
                        } label: {
                            epopModuleCard(
                                title: "語境填空",
                                subtitle: "提示＋語音打字",
                                icon: "text.insert",
                                badge: "+20 XP",
                                color: Color(hex: "#EA580C")
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            GrammarBuilderView().environmentObject(appState)
                        } label: {
                            epopModuleCard(
                                title: "文法排排看",
                                subtitle: "排卡學句型解析",
                                icon: "rectangle.3.offgrid.fill",
                                badge: "+25 XP",
                                color: Color(hex: "#7C3AED")
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            ListeningShadowingView().environmentObject(appState)
                        } label: {
                            epopModuleCard(
                                title: "聽力與跟讀",
                                subtitle: "美英澳口音＋評分",
                                icon: "ear.and.waveform",
                                badge: "TOEIC 必練",
                                color: Color(hex: "#0284C7")
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            RoleplayHubView().environmentObject(appState)
                        } label: {
                            epopModuleCard(
                                title: "實戰對話",
                                subtitle: "6 大情境＋點字查詞",
                                icon: "bubble.left.and.bubble.right.fill",
                                badge: "+30 XP",
                                color: Color(hex: "#0F766E")
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // Mistake Notebook & Adaptive Placement Test Quick Row
                    HStack(spacing: 12) {
                        NavigationLink {
                            MistakeNotebookView().environmentObject(appState)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "book.pages.fill")
                                    .font(.title3)
                                    .foregroundStyle(.red)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("錯題筆記本")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text("\(appState.unresolvedMistakes.count) 題待攻克")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(14)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            PlacementTestView().environmentObject(appState)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.title3)
                                    .foregroundStyle(Color(hex: "#2563EB"))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("程度診斷")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text("20 題測詞彙量")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(14)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    // 5-Second Speaking Challenge
                    NavigationLink {
                        PronunciationView().environmentObject(appState)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: "#D97706"), Color(hex: "#B45309")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 50, height: 50)
                                Image(systemName: "waveform.and.mic")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text("5 秒開口發音挑戰")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    if appState.stats.pronunciationBestStreak > 0 {
                                        Text("最佳連勝 \(appState.stats.pronunciationBestStreak)")
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.16), in: Capsule())
                                            .foregroundStyle(.orange)
                                    }
                                }
                                Text("看字在 5 秒內大聲唸出，檢核單字發音準確度")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    // Classic Vocabulary Quizzes
                    Text("單字快速測驗（目前字庫：\(appState.activeDeck?.cefr ?? "B1")）")
                        .font(.headline)
                        .padding(.top, 2)

                    VStack(spacing: 10) {
                        ForEach(QuizMode.allCases) { mode in
                            NavigationLink {
                                QuizView(mode: mode).environmentObject(appState)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: mode.icon)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(mode.tint)
                                        .frame(width: 42, height: 42)
                                        .background(mode.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(mode.title)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(.primary)
                                        Text(mode.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(12)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("全方位練習")
        }
    }

    private var epopLevelBanner: some View {
        let level = appState.currentCEFRLevel
        return HStack(spacing: 14) {
            Text(level.companionEmoji)
                .font(.system(size: 40))
                .frame(width: 56, height: 56)
                .background(Color(hex: level.accentHex).opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("Lv.\(level.levelNumber) \(level.cefrCode)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color(hex: level.accentHex))
                    Text(level.companionTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text("預估詞彙量 \(appState.effectiveEstimatedVocab.formatted()) 字 ・ 總經驗 \(appState.stats.totalXP) XP")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func epopModuleCard(title: String, subtitle: String, icon: String, badge: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Spacer()
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(color.opacity(0.14), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
