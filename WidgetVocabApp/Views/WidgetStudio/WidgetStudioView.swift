import SwiftUI
import WidgetKit

/// Interactive preview studio showing how Lock Screen & Home Screen widgets look + clear iPhone setup instructions.
struct WidgetStudioView: View {
    @EnvironmentObject private var appState: AppState

    @State private var previewWordIndex = 0
    @State private var showPhoneticPreview = true

    private var previewWord: VocabWord {
        SharedStore.shared.wordForWidget(
            deckId: appState.activeDeckId,
            timeSlot: previewWordIndex,
            widgetSlot: 1
        )
    }

    private var secondLockScreenWord: VocabWord {
        SharedStore.shared.wordForWidget(
            deckId: appState.activeDeckId,
            timeSlot: previewWordIndex,
            widgetSlot: 2
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Live Lock Screen Preview
                    lockScreenMockup

                    // Live Home Screen Preview (Medium)
                    homeScreenMockup

                    // Interactive preview controls
                    controlsCard

                    // Step-by-step iPhone instructions
                    setupGuideCard

                    // Sync status note
                    appGroupStatusCard
                }
                .padding(18)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("小工具預覽與設定")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        previewWordIndex += 1
                    } label: {
                        Label("換預覽字", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
            }
        }
    }

    // MARK: - iPhone Lock Screen Mockup

    private var lockScreenMockup: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("鎖定畫面小工具預覽（支援多顆顯示不同單字）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#0F172A"), Color(hex: "#1E293B"), Color(hex: "#334155")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                VStack(spacing: 12) {
                    Text("12月19日 星期六")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.8))

                    Text("09:41")
                        .font(.system(size: 58, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.top, -8)

                    // Two independent Lock Screen rectangular widgets side by side
                    HStack(spacing: 10) {
                        lockScreenPill(word: previewWord, slotTag: "#1")
                        lockScreenPill(word: secondLockScreenWord, slotTag: "#2")
                    }
                }
                .padding(18)
            }
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
        }
    }

    private func lockScreenPill(word: VocabWord, slotTag: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(word.formattedWord(style: appState.preferredCasing))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 2)
                Text(slotTag)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            if showPhoneticPreview && !word.shortPhonetic.isEmpty {
                Text(word.shortPhonetic)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
            Text(word.shortMeaning)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
    }

    // MARK: - Home Screen Medium Widget Mockup

    private var homeScreenMockup: some View {
        let theme = appState.preferredTheme
        let word = previewWord
        return VStack(alignment: .leading, spacing: 10) {
            Text("主畫面中尺寸小工具預覽（可直接點按鈕換字／標記已學會）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(appState.activeDeck?.cefr ?? "B1")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.accentColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(theme.badgeBackground, in: Capsule())

                    if !word.pos.isEmpty {
                        Text(word.pos)
                            .font(.system(size: 11, weight: .semibold, design: .serif))
                            .italic()
                            .foregroundStyle(theme.secondaryText)
                    }
                    Spacer()
                    Label("已學會", systemImage: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.badgeBackground, in: Capsule())
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                        .frame(width: 24, height: 24)
                        .background(theme.primaryText.opacity(0.1), in: Circle())
                        .onTapGesture { previewWordIndex += 1 }
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(word.formattedWord(style: appState.preferredCasing))
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    if showPhoneticPreview && !word.shortPhonetic.isEmpty {
                        Text(word.displayPhonetic)
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                            .lineLimit(1)
                    }
                }

                Text(word.shortMeaning)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(theme.primaryText.opacity(0.92))
                    .lineLimit(2)

                if !word.exampleEn.isEmpty {
                    Text(word.exampleEn)
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondaryText)
                        .lineLimit(1)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: theme.backgroundColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        }
    }

    // MARK: - Appearance & Casing Controls

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("外觀樣式預覽")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(WidgetThemeStyle.allCases) { style in
                        Button {
                            appState.updateWidgetPreferences(theme: style)
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(style.backgroundColors.first ?? .black)
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(.secondary.opacity(0.4), lineWidth: 1))
                                Text(style.displayName)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                appState.preferredTheme == style
                                    ? Color(hex: "#B45309").opacity(0.16)
                                    : Color.primary.opacity(0.05),
                                in: Capsule()
                            )
                            .foregroundStyle(appState.preferredTheme == style ? Color(hex: "#B45309") : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Picker("英文大小寫", selection: Binding(
                get: { appState.preferredCasing },
                set: { appState.updateWidgetPreferences(casing: $0) }
            )) {
                ForEach(WordCasingStyle.allCases) { style in
                    Text(style.label).tag(style)
                }
            }
            .pickerStyle(.segmented)

            Toggle("小工具顯示音標 / 假名", isOn: $showPhoneticPreview)
                .font(.subheadline)

            Button {
                WidgetCenter.shared.reloadAllTimelines()
            } label: {
                Label("立即重新整理所有 iPhone 小工具", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color(hex: "#B45309").opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color(hex: "#B45309"))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Step-by-Step iPhone Setup Guide

    private var setupGuideCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("如何加到 iPhone 鎖定畫面與主畫面")
                .font(.headline)

            guideRow(num: "1", title: "鎖定畫面小工具", detail: "長按 iPhone 鎖定畫面 → 點「自訂」→ 選「鎖定畫面」→ 點時鐘下方區塊 → 搜尋「詞瞥」即可加入矩形、圓形或單行小工具。")
            guideRow(num: "2", title: "一次放兩顆不同單字", detail: "點一下已加入的小工具進入編輯，把第二顆的「小工具編號」改成「第 2 顆」，兩顆就會永遠顯示不同單字！")
            guideRow(num: "3", title: "主畫面互動小工具", detail: "長按主畫面空白處 → 左上角「編輯 → 加入小工具」→ 搜尋「詞瞥」→ 長按小工具選「編輯小工具」，可自選單字庫（A1–C2 / JLPT / 自訂卡組）、主題與換字頻率。")
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func guideRow(num: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(num)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color(hex: "#B45309"), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var appGroupStatusCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: AppConfig.isAppGroupAvailable ? "checkmark.shield.fill" : "info.circle.fill")
                .foregroundStyle(AppConfig.isAppGroupAvailable ? .green : .blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(AppConfig.isAppGroupAvailable ? "App Groups 跨程序同步已啟用" : "個人免費 Apple ID 相容模式")
                    .font(.caption.weight(.bold))
                Text(
                    AppConfig.isAppGroupAvailable
                        ? "自訂卡組與已學會進度會即時同步至所有鎖定／主畫面小工具。"
                        : "所有內建 A1–C2 與 JLPT 小工具（含多顆不同單字、換字按鈕與點擊跳轉發音）皆可直接使用；若你有付費 Apple Developer 帳號，可在 Xcode 啟用 App Groups 以同步自訂卡組至小工具。"
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
