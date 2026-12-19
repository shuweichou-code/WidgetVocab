import SwiftUI

struct RoleplayMessage: Identifiable {
    let id = UUID()
    let isPartner: Bool
    let textEn: String
    let textZh: String
    let coachTip: String?
}

/// Epop's Practical Scenario Roleplay Hub (實戰情境對話) with 6 real-life scenarios.
struct RoleplayHubView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("沉浸式實戰情境口說")
                        .font(.headline)
                    Text("支援點擊對話中任何不懂的英文單字即時查義並收藏進單字本，也可直接開口語音回覆！")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ForEach(EpopCurriculum.roleplayScenarios) { scenario in
                    NavigationLink {
                        RoleplaySessionView(scenario: scenario)
                            .environmentObject(appState)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: scenario.icon)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 54, height: 54)
                                .background(Color(hex: scenario.accentHex), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(scenario.title)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(scenario.cefr)
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Color(hex: scenario.accentHex).opacity(0.14), in: Capsule())
                                        .foregroundStyle(Color(hex: scenario.accentHex))
                                }
                                Text(scenario.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                Text("對話角色：\(scenario.partnerName)（\(scenario.partnerRole)）・\(scenario.turns.count) 回合")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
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
                }
            }
            .padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("實戰情境對話")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Interactive multi-turn dialogue simulator with tappable word lookup (詞彙聯動) + voice reply.
struct RoleplaySessionView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @StateObject private var recognizer = SentenceSpeechRecognizer()
    @Environment(\.dismiss) private var dismiss

    let scenario: RoleplayScenario

    @State private var messages: [RoleplayMessage] = []
    @State private var turnIndex = 0
    @State private var showTranslations = true
    @State private var isFinished = false
    @State private var inspectedWord: VocabWord? = nil
    @State private var lastToast: String? = nil

    private var currentTurn: RoleplayTurn? {
        guard turnIndex < scenario.turns.count else { return nil }
        return scenario.turns[turnIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(messages) { msg in
                            messageBubble(msg)
                                .id(msg.id)
                        }

                        if isFinished {
                            completionBanner
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            if !isFinished, let turn = currentTurn {
                replyComposer(for: turn)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(scenario.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(showTranslations ? "隱藏中譯" : "顯示中譯") {
                    showTranslations.toggle()
                }
                .font(.caption.weight(.semibold))
            }
        }
        .onAppear {
            if messages.isEmpty {
                startScenario()
            }
        }
        .onDisappear {
            recognizer.stop()
            speech.stop()
        }
        .sheet(item: $inspectedWord) { word in
            WordDetailSheet(word: word)
                .environmentObject(appState)
        }
        .overlay(alignment: .top) {
            if let toast = lastToast {
                Text(toast)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private func startScenario() {
        messages = []
        turnIndex = 0
        isFinished = false
        if let first = scenario.turns.first {
            messages.append(RoleplayMessage(
                isPartner: true,
                textEn: first.partnerLineEn,
                textZh: first.partnerLineZh,
                coachTip: nil
            ))
            speech.speak(first.partnerLineEn, language: "en")
        }
    }

    private func messageBubble(_ msg: RoleplayMessage) -> some View {
        VStack(alignment: msg.isPartner ? .leading : .trailing, spacing: 6) {
            if msg.isPartner {
                HStack(spacing: 6) {
                    Text(scenario.partnerName)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Button {
                        speech.speak(msg.textEn, language: "en")
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption2)
                            .foregroundStyle(Color(hex: scenario.accentHex))
                    }
                    Text("・點單字可查詞")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                // Tappable words so learners can look up & bookmark any unfamiliar word straight from dialogue!
                VStack(alignment: .leading, spacing: 6) {
                    WrapFlowLayout(spacing: 4, rowSpacing: 4) {
                        ForEach(Array(msg.textEn.split(separator: " ").enumerated()), id: \.offset) { _, token in
                            let wordStr = String(token)
                            Button {
                                if let found = appState.lookupDialogueWord(wordStr) {
                                    inspectedWord = found
                                } else {
                                    showToast("「\(wordStr)」為常用基本詞")
                                }
                            } label: {
                                Text(wordStr)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 2)
                                    .padding(.vertical, 1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if showTranslations {
                        Text(msg.textZh)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .trailing, spacing: 6) {
                    Text(msg.textEn)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(Color(hex: scenario.accentHex), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    if let tip = msg.coachTip {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text(tip)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func replyComposer(for turn: RoleplayTurn) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()

            HStack {
                Label("你的任務：\(turn.missionZh)", systemImage: "flag.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(hex: scenario.accentHex))
                Spacer()
            }

            // Guided natural replies (tap to say & learn)
            ForEach(turn.options) { opt in
                Button {
                    submitReply(
                        textEn: opt.textEn,
                        textZh: opt.meaningZh,
                        coachTip: "重點表達「\(opt.highlightPhrase)」— \(opt.coachTipZh)"
                    )
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(opt.textEn)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        HStack {
                            Text(opt.meaningZh)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(opt.highlightPhrase)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color(hex: scenario.accentHex))
                        }
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            // Free Voice Reply Button
            Button {
                if recognizer.isListening {
                    recognizer.stop()
                    let spoken = recognizer.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !spoken.isEmpty {
                        let tokens = Set(SentenceSpeechRecognizer.normalizeTokens(spoken))
                        let hitCount = turn.keywords.filter { tokens.contains($0) }.count
                        let feedback = hitCount >= 1
                            ? "語音自然通順！你成功用出了道地關鍵表達（+30 XP）。"
                            : "很棒的嘗試！你也可以參考上方示範句的道地說法（+25 XP）。"
                        submitReply(textEn: spoken, textZh: "", coachTip: feedback, bonusXP: hitCount >= 1 ? 30 : 25)
                    }
                } else {
                    recognizer.start(language: "en")
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: recognizer.isListening ? "stop.fill" : "mic.fill")
                    Text(recognizer.isListening ? (recognizer.transcript.isEmpty ? "聆聽中… 說完點此送出" : "送出：\(recognizer.transcript)") : "或直接按這裡「開口自由回覆」")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(recognizer.isListening ? Color.red : Color(hex: scenario.accentHex), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .background(Color(uiColor: .systemBackground))
    }

    private func submitReply(textEn: String, textZh: String, coachTip: String, bonusXP: Int = 25) {
        recognizer.stop()
        messages.append(RoleplayMessage(isPartner: false, textEn: textEn, textZh: textZh, coachTip: coachTip))
        appState.awardXP(bonusXP, skill: .speaking)
        speech.speak(textEn, language: "en")

        if turnIndex + 1 < scenario.turns.count {
            turnIndex += 1
            let nextTurn = scenario.turns[turnIndex]
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                messages.append(RoleplayMessage(
                    isPartner: true,
                    textEn: nextTurn.partnerLineEn,
                    textZh: nextTurn.partnerLineZh,
                    coachTip: nil
                ))
                speech.speak(nextTurn.partnerLineEn, language: "en")
            }
        } else {
            isFinished = true
        }
    }

    private var completionBanner: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 42))
                .foregroundStyle(.green)
            Text("情境對話通關成功！")
                .font(.headline)
            Text("你已完成「\(scenario.title)」全回合實戰演練，可以重玩挑戰用不同說法開口回覆。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button("再練一次") {
                    startScenario()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(hex: scenario.accentHex))

                Button("換其他情境") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func showToast(_ text: String) {
        withAnimation { lastToast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { lastToast = nil }
        }
    }
}
