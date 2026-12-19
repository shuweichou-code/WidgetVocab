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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Active deck banner
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("目前練習字庫")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(appState.activeDeck?.name ?? "B1 牛津核心")
                                .font(.headline)
                        }
                        Spacer()
                        Text("共 \(appState.activeDeck?.wordCount ?? 0) 字")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(hex: "#B45309").opacity(0.12), in: Capsule())
                            .foregroundStyle(Color(hex: "#B45309"))
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Signature 5-second Pronunciation Practice Card
                    NavigationLink {
                        PronunciationView()
                            .environmentObject(appState)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: "#D97706"), Color(hex: "#B45309")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 56, height: 56)
                                Image(systemName: "waveform.and.mic")
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("開口發音練習")
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text("5秒挑戰")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.16), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                                Text("螢幕出字後 5 秒內大聲唸出，即時語音辨識檢核並累積連勝！")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)

                                if appState.stats.pronunciationBestStreak > 0 {
                                    Text("最佳發音連勝：\(appState.stats.pronunciationBestStreak) 題")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Color(hex: "#B45309"))
                                }
                            }

                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(16)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    // Interactive Quizzes
                    Text("單字互動測驗")
                        .font(.headline)
                        .padding(.top, 4)

                    VStack(spacing: 12) {
                        ForEach(QuizMode.allCases) { mode in
                            NavigationLink {
                                QuizView(mode: mode)
                                    .environmentObject(appState)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: mode.icon)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(mode.tint)
                                        .frame(width: 48, height: 48)
                                        .background(mode.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                                    VStack(alignment: .leading, spacing: 3) {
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
                                .padding(14)
                                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Accuracy summary
                    if appState.stats.quizAttemptTotal > 0 {
                        let pct = Int(round(Double(appState.stats.quizCorrectTotal) / Double(appState.stats.quizAttemptTotal) * 100))
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(.green)
                            Text("累計測驗正確率：\(pct)%（\(appState.stats.quizCorrectTotal) / \(appState.stats.quizAttemptTotal) 題）")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(18)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("測驗與發音")
        }
    }
}
