import SwiftUI

/// Dedicated "通勤實戰 (方案 A)" Tab supporting 1-tap switching between
/// 🚗 Driving Hands-Free Mode (default 15 min) and 📖 Interactive Mode.
struct PlanACommuteView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var engine = PlanASessionEngine()
    @ObservedObject private var tutor = AITutorService.shared

    @State private var showTopicPicker = false
    @State private var showAISettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Top Unified Control Strip (Mode Switch + Duration + 3-Stage Progress Bar)
                topControlHeader

                // Body switches seamlessly between Driving Cockpit and Interactive Plan A
                if engine.uiMode == .driving {
                    DrivingDashboardView(engine: engine, showTopicPicker: $showTopicPicker, showAISettings: $showAISettings)
                        .environmentObject(appState)
                } else {
                    InteractivePlanAView(engine: engine, showTopicPicker: $showTopicPicker, showAISettings: $showAISettings)
                        .environmentObject(appState)
                }
            }
            .background((engine.uiMode == .driving ? Color(hex: "#0B1020") : Color(uiColor: .systemGroupedBackground)).ignoresSafeArea())
            .navigationTitle("通勤實戰")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(engine.uiMode == .driving ? .dark : nil, for: .navigationBar)
            .toolbarBackground(engine.uiMode == .driving ? Color(hex: "#0B1020") : Color(uiColor: .systemBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showTopicPicker = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: engine.selectedTopic.icon)
                                .font(.caption)
                            Text(engine.selectedTopic.title)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            (engine.uiMode == .driving ? Color.white.opacity(0.14) : Color(hex: "#B45309").opacity(0.12)),
                            in: Capsule()
                        )
                        .foregroundStyle(engine.uiMode == .driving ? Color.white : Color(hex: "#B45309"))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        Menu {
                            ForEach(CommuteDurationOption.allCases) { opt in
                                Button {
                                    engine.durationOption = opt
                                } label: {
                                    if engine.durationOption == opt {
                                        Label(opt.label, systemImage: "checkmark")
                                    } else {
                                        Text(opt.label)
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "timer")
                                    .font(.caption)
                                Text(engine.isSessionRunning ? engine.remainingFormatted : "\(engine.durationOption.rawValue)分")
                                    .font(.caption.weight(.bold))
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                (engine.uiMode == .driving ? Color.white.opacity(0.14) : Color.primary.opacity(0.07)),
                                in: Capsule()
                            )
                            .foregroundStyle(engine.uiMode == .driving ? Color.white : Color.primary)
                        }

                        Button {
                            showAISettings = true
                        } label: {
                            Image(systemName: tutor.isConfigured ? "sparkles" : "key.fill")
                                .foregroundStyle(tutor.isConfigured ? Color.green : Color.orange)
                        }
                    }
                }
            }
            .onAppear {
                engine.attach(appState: appState)
            }
            .onDisappear {
                if engine.uiMode == .driving && !engine.isSessionRunning {
                    engine.stopEverything(resetSession: false)
                }
            }
            .sheet(isPresented: $showTopicPicker) {
                PlanATopicPickerSheet(engine: engine)
            }
            .sheet(isPresented: $showAISettings) {
                NavigationStack {
                    AISettingsView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("完成") { showAISettings = false }
                            }
                        }
                }
            }
        }
    }

    private var topControlHeader: some View {
        let isDark = (engine.uiMode == .driving)
        return VStack(spacing: 10) {
            // 1-Tap Mode Switcher: 🚗 Driving Hands-Free <-> 📖 Interactive Mode
            HStack(spacing: 6) {
                ForEach(CommuteUIMode.allCases) { mode in
                    let active = (engine.uiMode == mode)
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            engine.switchUIMode(to: mode)
                        }
                    } label: {
                        Label(mode.rawValue, systemImage: mode.icon)
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                active
                                    ? (mode == .driving ? Color(hex: "#EA580C") : Color(hex: "#2563EB"))
                                    : (isDark ? Color.white.opacity(0.08) : Color.primary.opacity(0.06)),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                            .foregroundStyle(active ? Color.white : (isDark ? Color.white.opacity(0.75) : Color.primary))
                    }
                    .buttonStyle(.plain)
                }
            }

            // 3-Stage Progress Bar (Tappable to jump stages anytime)
            HStack(spacing: 6) {
                ForEach(PlanAStage.allCases) { s in
                    let isCurrent = (engine.stage == s)
                    let isPassed = (engine.stage.rawValue > s.rawValue)
                    Button {
                        engine.jumpToStage(s)
                    } label: {
                        HStack(spacing: 4) {
                            if isPassed {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption2)
                            }
                            Text(s.shortTitle)
                                .font(.caption2.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            isCurrent
                                ? Color(hex: "#EA580C").opacity(isDark ? 0.35 : 0.16)
                                : (isPassed ? Color.green.opacity(isDark ? 0.22 : 0.12) : (isDark ? Color.white.opacity(0.06) : Color.primary.opacity(0.05))),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .stroke(isCurrent ? Color(hex: "#EA580C") : Color.clear, lineWidth: 1.2)
                        )
                        .foregroundStyle(
                            isCurrent
                                ? (isDark ? Color.orange : Color(hex: "#EA580C"))
                                : (isPassed ? Color.green : (isDark ? Color.white.opacity(0.6) : Color.secondary))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Thin overall commute progress line
            ProgressView(value: engine.overallProgress)
                .tint(Color(hex: "#EA580C"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(isDark ? Color(hex: "#121A30") : Color(uiColor: .secondarySystemGroupedBackground))
    }
}

// MARK: - 8 Topics + Custom Topic Picker Sheet

struct PlanATopicPickerSheet: View {
    @ObservedObject var engine: PlanASessionEngine
    @Environment(\.dismiss) private var dismiss

    @State private var customTitle = ""
    @State private var customRole = ""

    var body: some View {
        NavigationStack {
            List {
                Section("✏️ 自訂通勤對話主題") {
                    TextField("主題（例如：向客戶簡報新產品 / 國外租車）", text: $customTitle)
                    TextField("AI 扮演角色（選填，例如：Car Rental Agent）", text: $customRole)
                    Button {
                        engine.setCustomTopic(title: customTitle, partnerRole: customRole)
                        dismiss()
                    } label: {
                        Label("套用自訂主題", systemImage: "sparkles")
                            .fontWeight(.bold)
                    }
                    .disabled(customTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("8 大實戰生活・旅遊・商務・雅思主題") {
                    ForEach(PlanATopic.presets) { topic in
                        Button {
                            engine.selectTopic(topic)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: topic.icon)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Color(hex: topic.accentHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(topic.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(topic.category)
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(Color(hex: topic.accentHex).opacity(0.14), in: Capsule())
                                            .foregroundStyle(Color(hex: topic.accentHex))
                                    }
                                    Text(topic.openingEn)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                if engine.selectedTopic.id == topic.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color(hex: "#EA580C"))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("選擇通勤對話主題")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
