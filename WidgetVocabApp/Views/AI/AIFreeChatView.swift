import SwiftUI

struct AIFreeChatMessage: Identifiable {
    let id = UUID()
    let isPartner: Bool
    let textEn: String
    let textZh: String
    let grammarFeedbackZh: String?
    let betterWayEn: String?
}

struct AIChatPreset: Identifiable, Hashable {
    let id: String
    let title: String
    let partnerRole: String
    let openingEn: String
    let openingZh: String
    let icon: String
    let accentHex: String
}

/// Epop-style AI Free-Form Roleplay Conversation:
/// Speak or type ANYTHING in English -> AI replies naturally, corrects grammar in Traditional Chinese,
/// suggests a more native phrasing, and every English word is tappable for instant offline lookup.
struct AIFreeChatHubView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var tutor = AITutorService.shared

    @State private var customScenarioTitle = ""
    @State private var customPartnerRole = ""
    @State private var activeCustomPreset: AIChatPreset? = nil

    private let presets: [AIChatPreset] = [
        AIChatPreset(
            id: "ai_cafe", title: "咖啡廳閒聊與點餐", partnerRole: "Friendly café barista in Seattle",
            openingEn: "Hey there! Welcome in—what kind of coffee or tea are you in the mood for today?",
            openingZh: "嗨！歡迎光臨，今天想喝哪種咖啡或茶呢？",
            icon: "cup.and.saucer.fill", accentHex: "#B45309"
        ),
        AIChatPreset(
            id: "ai_interview", title: "外商英文面試實戰", partnerRole: "Warm but sharp tech hiring manager",
            openingEn: "Hi, thanks for making time today! Could you start by telling me a little about yourself and what excites you about this role?",
            openingZh: "嗨，謝謝今天撥空面試！可以先簡單介紹一下你自己，以及這份工作最吸引你的地方嗎？",
            icon: "briefcase.fill", accentHex: "#7C3AED"
        ),
        AIChatPreset(
            id: "ai_travel", title: "海外自由行突發狀況", partnerRole: "Helpful hotel concierge in Tokyo",
            openingEn: "Good evening! Welcome to our hotel. How was your flight, and is there anything I can help you plan for tomorrow?",
            openingZh: "晚安！歡迎入住本飯店。航班還順利嗎？明天行程有什麼我可以協助安排的嗎？",
            icon: "airplane", accentHex: "#2563EB"
        ),
        AIChatPreset(
            id: "ai_smalltalk", title: "美劇日常聊天練口說", partnerRole: "Friendly coworker grabbing lunch with you",
            openingEn: "Finally Friday! Do you have any fun plans for the weekend, or are you just going to relax?",
            openingZh: "終於星期五了！你週末有什麼好玩的計畫，還是打算好好放鬆？",
            icon: "bubble.left.and.bubble.right.fill", accentHex: "#0F766E"
        ),
        AIChatPreset(
            id: "ai_meeting", title: "跨國會議專案對焦", partnerRole: "Product lead on a global remote team",
            openingEn: "Thanks for hopping on! How are things progressing on your side, and are there any blockers we should discuss?",
            openingZh: "謝謝上線開會！你那邊進度如何？有沒有什麼卡關的地方需要大家討論？",
            icon: "person.3.fill", accentHex: "#0284C7"
        ),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Status / Free Setup Banner
                NavigationLink {
                    AISettingsView()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: tutor.isConfigured ? "checkmark.seal.fill" : "key.fill")
                            .font(.title2)
                            .foregroundStyle(tutor.isConfigured ? .green : Color(hex: "#B45309"))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tutor.isConfigured ? "免費 AI 已就緒（\(tutor.provider.shortBadge)）" : "先點這裡 30 秒設定免費 Gemini API Key")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary)
                            Text(tutor.isConfigured ? "點此切換模型或檢查設定・語音辨識由 iPhone 本機免費提供" : "免綁信用卡、個人練口說 NT$0！點開內附一步步申請按鈕")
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

                // Custom scenario builder
                VStack(alignment: .leading, spacing: 10) {
                    Text("自訂任意對話情境")
                        .font(.headline)
                    TextField("情境主題（例如：向醫生描述感冒症狀 / 紐約搭計程車）", text: $customScenarioTitle)
                        .font(.subheadline)
                        .padding(11)
                        .background(Color(uiColor: .systemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    TextField("AI 扮演角色（選填，例如：Clinic Doctor）", text: $customPartnerRole)
                        .font(.subheadline)
                        .padding(11)
                        .background(Color(uiColor: .systemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button {
                        let title = customScenarioTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        let role = customPartnerRole.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !title.isEmpty else { return }
                        activeCustomPreset = AIChatPreset(
                            id: "custom_\(UUID().uuidString.prefix(6))",
                            title: title,
                            partnerRole: role.isEmpty ? "Friendly native English conversation partner" : role,
                            openingEn: "Hi! I'm ready to practice '\(title)' with you. Go ahead and start whenever you're ready!",
                            openingZh: "嗨！我準備好陪你練習「\(title)」了，隨時可以開口或打字開始！",
                            icon: "sparkles",
                            accentHex: "#EA580C"
                        )
                    } label: {
                        Label("開始自訂 AI 自由對話", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .disabled(customScenarioTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Preset Scenarios
                Text("精選實戰情境")
                    .font(.headline)

                ForEach(presets) { preset in
                    NavigationLink {
                        AIFreeChatSessionView(preset: preset)
                            .environmentObject(appState)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: preset.icon)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color(hex: preset.accentHex), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(preset.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(preset.openingEn)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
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
            .padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("AI 自由口說對話")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $activeCustomPreset) { preset in
            AIFreeChatSessionView(preset: preset)
                .environmentObject(appState)
        }
    }
}

struct AIFreeChatSessionView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var tutor = AITutorService.shared
    @ObservedObject private var speech = SpeechService.shared
    @StateObject private var recognizer = SentenceSpeechRecognizer()

    let preset: AIChatPreset

    @State private var messages: [AIFreeChatMessage] = []
    @State private var apiHistory: [AIChatTurn] = []
    @State private var suggestedReplies: [String] = []
    @State private var draftText = ""
    @State private var isThinking = false
    @State private var errorMessage: String? = nil
    @State private var showTranslations = true
    @State private var showAISettings = false
    @State private var inspectedWord: VocabWord? = nil

    var body: some View {
        VStack(spacing: 0) {
            if !tutor.isConfigured {
                unconfiguredBanner
            }

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(messages) { msg in
                            chatBubble(msg)
                                .id(msg.id)
                        }

                        if isThinking {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("AI 正在思考回覆與文法建議…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .id("thinking")
                        }

                        if let err = errorMessage {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(err)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                Button("檢查 AI 設定") {
                                    showAISettings = true
                                }
                                .font(.caption.weight(.bold))
                            }
                            .padding(12)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            // Quick AI-suggested reply chips
            if !suggestedReplies.isEmpty && !isThinking {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestedReplies, id: \.self) { suggestion in
                            Button {
                                sendUserMessage(suggestion)
                            } label: {
                                Text("💡 \(suggestion)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color(hex: preset.accentHex).opacity(0.13), in: Capsule())
                                    .foregroundStyle(Color(hex: preset.accentHex))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                }
            }

            // Composer Bar (Voice + Text)
            VStack(spacing: 6) {
                Divider()
                HStack(spacing: 8) {
                    Button {
                        if recognizer.isListening {
                            recognizer.stop()
                            let spoken = recognizer.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !spoken.isEmpty {
                                draftText = spoken
                            }
                        } else {
                            recognizer.start(language: "en")
                        }
                    } label: {
                        Image(systemName: recognizer.isListening ? "stop.circle.fill" : "mic.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(recognizer.isListening ? Color.red : Color(hex: preset.accentHex), in: Circle())
                    }

                    TextField(recognizer.isListening ? "聆聽中… 說完點紅色停止" : "說或輸入你的英文回覆…", text: $draftText, axis: .vertical)
                        .lineLimit(1...3)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .onSubmit {
                            sendUserMessage(draftText)
                        }

                    Button {
                        sendUserMessage(draftText)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isThinking ? Color.secondary.opacity(0.4) : Color(hex: preset.accentHex))
                    }
                    .disabled(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isThinking)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }
            .background(Color(uiColor: .systemBackground))
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(preset.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button(showTranslations ? "隱藏中譯" : "顯示中譯") {
                        showTranslations.toggle()
                    }
                    .font(.caption.weight(.semibold))
                    Button {
                        showAISettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
        }
        .onAppear {
            if messages.isEmpty {
                messages.append(AIFreeChatMessage(
                    isPartner: true,
                    textEn: preset.openingEn,
                    textZh: preset.openingZh,
                    grammarFeedbackZh: nil,
                    betterWayEn: nil
                ))
                apiHistory.append(AIChatTurn(isUser: false, text: preset.openingEn))
                speech.speak(preset.openingEn, language: "en")
            }
        }
        .onDisappear {
            recognizer.stop()
            speech.stop()
        }
        .onChange(of: recognizer.transcript) { _, newValue in
            if recognizer.isListening && !newValue.isEmpty {
                draftText = newValue
            }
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
        .sheet(item: $inspectedWord) { word in
            WordDetailSheet(word: word)
                .environmentObject(appState)
        }
    }

    private var unconfiguredBanner: some View {
        Button {
            showAISettings = true
        } label: {
            HStack {
                Image(systemName: "sparkles")
                Text("尚未設定免費 Gemini API Key，點此 30 秒完成設定即可開聊！")
                    .font(.caption.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
            }
            .padding(12)
            .background(Color.orange.opacity(0.16))
            .foregroundStyle(Color(hex: "#B45309"))
        }
        .buttonStyle(.plain)
    }

    private func chatBubble(_ msg: AIFreeChatMessage) -> some View {
        VStack(alignment: msg.isPartner ? .leading : .trailing, spacing: 6) {
            if msg.isPartner {
                // Grammar coaching card for the learner's previous message!
                if let feedback = msg.grammarFeedbackZh, !feedback.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("AI 教練即時回饋", systemImage: "wand.and.stars")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.orange)
                        Text(feedback)
                            .font(.caption)
                            .foregroundStyle(.primary)
                        if let better = msg.betterWayEn, !better.isEmpty {
                            HStack(alignment: .top, spacing: 6) {
                                Text("更道地說法：\(better)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color(hex: "#0F766E"))
                                Spacer()
                                Button {
                                    speech.speak(better, language: "en")
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.caption)
                                        .foregroundStyle(Color(hex: "#0F766E"))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Partner English bubble with tappable words + speaker button
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("AI 夥伴")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        Button {
                            speech.speak(msg.textEn, language: "en")
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.caption2)
                                .foregroundStyle(Color(hex: preset.accentHex))
                        }
                        Text("・點單字可查詞")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    WrapFlowLayout(spacing: 4, rowSpacing: 4) {
                        ForEach(Array(msg.textEn.split(separator: " ").enumerated()), id: \.offset) { _, token in
                            let w = String(token)
                            Button {
                                if let found = appState.lookupDialogueWord(w) {
                                    inspectedWord = found
                                }
                            } label: {
                                Text(w)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if showTranslations && !msg.textZh.isEmpty {
                        Text(msg.textZh)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                Text(msg.textEn)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(13)
                    .background(Color(hex: preset.accentHex), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: msg.isPartner ? .leading : .trailing)
    }

    private func sendUserMessage(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isThinking else { return }

        recognizer.stop()
        draftText = ""
        errorMessage = nil
        messages.append(AIFreeChatMessage(isPartner: false, textEn: text, textZh: "", grammarFeedbackZh: nil, betterWayEn: nil))
        isThinking = true

        let snapshotHistory = apiHistory
        Task {
            do {
                let res = try await tutor.roleplayTurn(
                    scenarioTitle: preset.title,
                    partnerRole: preset.partnerRole,
                    history: snapshotHistory,
                    userMessage: text
                )
                apiHistory.append(AIChatTurn(isUser: true, text: text))
                apiHistory.append(AIChatTurn(isUser: false, text: res.partnerReplyEn))
                messages.append(AIFreeChatMessage(
                    isPartner: true,
                    textEn: res.partnerReplyEn,
                    textZh: res.partnerReplyZh,
                    grammarFeedbackZh: res.grammarFeedbackZh,
                    betterWayEn: res.betterWayToSayEn
                ))
                suggestedReplies = res.suggestedReplies
                appState.awardXP(30, skill: .speaking)
                speech.speak(res.partnerReplyEn, language: "en")
            } catch {
                errorMessage = error.localizedDescription
            }
            isThinking = false
        }
    }
}
