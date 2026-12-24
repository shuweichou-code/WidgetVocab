import SwiftUI

/// Anti-glare dark eyes-free Driving Cockpit UI with oversized readable text,
/// live target-word badges, automatic silence detection (VAD), and a giant blind-tap button.
struct DrivingDashboardView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject var engine: PlanASessionEngine
    @ObservedObject private var wavRecorder: WavAudioRecorder
    @ObservedObject private var tutor = AITutorService.shared

    @Binding var showTopicPicker: Bool
    @Binding var showAISettings: Bool

    init(engine: PlanASessionEngine, showTopicPicker: Binding<Bool>, showAISettings: Binding<Bool>) {
        self.engine = engine
        self._wavRecorder = ObservedObject(wrappedValue: engine.wavRecorder)
        self._showTopicPicker = showTopicPicker
        self._showAISettings = showAISettings
    }

    var body: some View {
        VStack(spacing: 14) {
            // 🎯 Giant Target Words Mission Strip
            if !engine.targetWords.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(engine.targetWords) { mission in
                            HStack(spacing: 6) {
                                Image(systemName: mission.isCompleted ? "checkmark.circle.fill" : "target")
                                    .foregroundStyle(mission.isCompleted ? Color.green : Color.orange)
                                Text(mission.word.word)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                (mission.isCompleted ? Color.green : Color.orange).opacity(0.22),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().stroke(mission.isCompleted ? Color.green : Color.orange, lineWidth: 1.5)
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 4)
            }

            // API Key quick warning if missing
            if !tutor.isConfigured {
                Button {
                    showAISettings = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "key.fill")
                        Text("尚未設定免費 Gemini API Key，點此 30 秒完成設定")
                            .font(.caption.weight(.bold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.24), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(Color.orange)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
            }

            // High-Contrast Oversized Prompt Card
            VStack(spacing: 10) {
                Text(engine.stage.fullTitle)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.18), in: Capsule())

                Text(engine.drivingHeadline)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.65)
                    .lineLimit(4)
                    .padding(.horizontal, 6)

                Text(engine.drivingSubheadline)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Color(hex: "#16203A"), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)

            // GIANT BLIND-TAP DRIVING ACTION BUTTON (Lower Half of Screen)
            Button {
                engine.handleDrivingPrimaryTap()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(primaryButtonGradient)

                    // Live pulsing voice ring while recording
                    if engine.drivingStatus == .listening {
                        Circle()
                            .stroke(Color.white.opacity(0.25), lineWidth: 10)
                            .scaleEffect(1.0 + CGFloat(wavRecorder.audioLevel) * 0.45)
                            .frame(width: 110, height: 110)
                            .animation(.easeOut(duration: 0.12), value: wavRecorder.audioLevel)
                    }

                    VStack(spacing: 12) {
                        Image(systemName: primaryButtonIcon)
                            .font(.system(size: 46, weight: .bold))
                            .foregroundStyle(.white)

                        Text(primaryButtonTitle)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)

                        Text(primaryButtonHint)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.white.opacity(0.86))
                    }
                    .padding(20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)

            // Two Big Corner Quick Controls (Slow Repeat + Next Stage)
            HStack(spacing: 12) {
                Button {
                    engine.handleDrivingSlowRepeat()
                } label: {
                    Label("0.75x 慢速重唸", systemImage: "tortoise.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    engine.handleDrivingNextAction()
                } label: {
                    Label(engine.stage == .review ? "完成打卡" : "下一題 / 階段", systemImage: "forward.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            Text("方向盤控制：播放/暫停＝說話或暫停 · 下一首＝下一階段 · 上一首＝慢速重唸")
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
        }
        .background(Color(hex: "#0B1020").ignoresSafeArea())
    }

    private var primaryButtonGradient: LinearGradient {
        switch engine.drivingStatus {
        case .listening:
            return LinearGradient(colors: [Color(hex: "#DC2626"), Color(hex: "#991B1B")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .thinking:
            return LinearGradient(colors: [Color(hex: "#4F46E5"), Color(hex: "#312E81")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .completed:
            return LinearGradient(colors: [Color(hex: "#16A34A"), Color(hex: "#166534")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .paused, .idle:
            return LinearGradient(colors: [Color(hex: "#EA580C"), Color(hex: "#B45309")], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .speakingPrompt:
            return LinearGradient(colors: [Color(hex: "#1E293B"), Color(hex: "#0F172A")], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var primaryButtonIcon: String {
        switch engine.drivingStatus {
        case .listening: return "waveform.circle.fill"
        case .thinking: return "sparkles"
        case .completed: return "checkmark.seal.fill"
        case .paused: return "play.fill"
        case .idle: return "car.fill"
        case .speakingPrompt: return "speaker.wave.3.fill"
        }
    }

    private var primaryButtonTitle: String {
        if !engine.isSessionRunning {
            return "開始 \(engine.durationOption.rawValue) 分鐘開車實戰"
        }
        switch engine.drivingStatus {
        case .listening: return "正在聆聽中…（點我立即送出）"
        case .thinking: return "AI 教練分析發音與回覆中…"
        case .completed: return "已完賽！點我再開始一輪"
        case .paused: return "點我繼續通勤練習"
        case .idle: return "開始開車實戰"
        case .speakingPrompt: return "播報中（點我暫停）"
        }
    }

    private var primaryButtonHint: String {
        switch engine.drivingStatus {
        case .listening: return "講完停頓約 1.6 秒會自動送出・卡詞可直接夾雜中文"
        case .thinking: return "WAV 原音已直傳免費 Gemini 分析發音與文法，稍候自動回覆"
        case .completed: return "+30 XP 完賽獎勵已入帳，下車後可看完整升級句"
        case .paused: return "螢幕已保持常亮・行車安全第一"
        case .idle: return "全語音引導：①打底設目標字 → ②AI 對話 → ③升級句快刷"
        case .speakingPrompt: return "全螢幕下半部皆可盲按暫停，無需低頭看字"
        }
    }
}
