import SwiftUI

/// Interactive visual version of Plan A (for desk / MRT / HSR / passenger):
/// ① Warmup cards with 🎤 跟讀唸 + 🎯 設目標字
/// ② Toko multimodal WAV voice/text chat + 🎯 Target Word bar + 🔍 卡詞救星 + Native Upgrade cards
/// ③ Muscle-memory shadowing review (❌ original -> ✅ AI native upgrade) + ⭐ Save to SRS + 完賽打卡
struct InteractivePlanAView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject var engine: PlanASessionEngine
    @ObservedObject private var speech = SpeechService.shared
    @ObservedObject private var wavRecorder: WavAudioRecorder
    @ObservedObject private var shadowChecker: SentenceSpeechRecognizer
    @ObservedObject private var tutor = AITutorService.shared

    @Binding var showTopicPicker: Bool
    @Binding var showAISettings: Bool

    @State private var draftInput = ""
    @State private var showStuckWordSheet = false
    @State private var inspectedWord: VocabWord? = nil
    @State private var warmupShadowScore: Int? = nil
    @State private var activeReviewShadowId: UUID? = nil

    init(engine: PlanASessionEngine, showTopicPicker: Binding<Bool>, showAISettings: Binding<Bool>) {
        self.engine = engine
        self._wavRecorder = ObservedObject(wrappedValue: engine.wavRecorder)
        self._shadowChecker = ObservedObject(wrappedValue: engine.speechRecognizer)
        self._showTopicPicker = showTopicPicker
        self._showAISettings = showAISettings
    }

    var body: some View {
        VStack(spacing: 0) {
            // 🎯 Persistent Target Words Mission Bar
            targetWordsMissionBar

            switch engine.stage {
            case .warmup:
                stageOneWarmupView
            case .speaking:
                stageTwoTokoChatView
            case .review:
                stageThreeReviewView
            }
        }
        .sheet(isPresented: $showStuckWordSheet) {
            StuckWordRescueSheet(scenarioTitle: engine.selectedTopic.title) { inserted in
                if draftInput.isEmpty {
                    draftInput = inserted
                } else {
                    draftInput += " " + inserted
                }
            }
        }
        .sheet(item: $inspectedWord) { word in
            WordDetailSheet(word: word)
                .environmentObject(appState)
        }
    }

    // MARK: - 🎯 Persistent Today's Target Words Bar

    private var targetWordsMissionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Text("🎯 今日目標字")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)

                if engine.targetWords.isEmpty {
                    Text("在 ① 打底中挑選 1–2 個字加入任務")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                } else {
                    ForEach(engine.targetWords) { mission in
                        HStack(spacing: 4) {
                            Image(systemName: mission.isCompleted ? "checkmark.square.fill" : "square")
                                .font(.caption2)
                                .foregroundStyle(mission.isCompleted ? .green : Color(hex: "#EA580C"))
                            Text(mission.word.word)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(mission.isCompleted ? Color.green : Color.primary)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            (mission.isCompleted ? Color.green : Color(hex: "#EA580C")).opacity(0.12),
                            in: Capsule()
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(uiColor: .systemBackground))
    }

    // MARK: - Stage ①: Warmup & Pick Target Words

    private var stageOneWarmupView: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let word = engine.currentWarmupWord {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("① 輸入與打底（先跟讀再設目標字）")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#EA580C"))
                            Spacer()
                            Button {
                                engine.nextWarmupWord()
                                warmupShadowScore = nil
                                shadowChecker.stop()
                            } label: {
                                Label("換下一個字", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption.weight(.semibold))
                            }
                        }

                        Text(word.word)
                            .font(.system(size: 36, weight: .bold, design: .serif))
                            .minimumScaleFactor(0.65)
                            .lineLimit(1)

                        if !word.displayPhonetic.isEmpty {
                            Text("\(word.displayPhonetic)  \(word.pos)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Text(word.fullMeaning)
                            .font(.title3.weight(.semibold))

                        if !word.exampleEn.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(alignment: .top) {
                                    Text(word.exampleEn)
                                        .font(.body)
                                    Spacer()
                                    Button {
                                        speech.speak(word.exampleEn, language: "en", slow: false)
                                    } label: {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .foregroundStyle(Color(hex: "#EA580C"))
                                    }
                                }
                                if !word.exampleZh.isEmpty {
                                    Text(word.exampleZh)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(12)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        // 🎤 跟讀唸 + 🎯 設目標字
                        HStack(spacing: 10) {
                            Button {
                                if shadowChecker.isListening {
                                    shadowChecker.stop()
                                    let eval = SentenceSpeechRecognizer.evaluateShadowing(
                                        spoken: shadowChecker.transcript,
                                        target: word.exampleEn.isEmpty ? word.word : word.exampleEn
                                    )
                                    warmupShadowScore = eval.score
                                } else {
                                    warmupShadowScore = nil
                                    shadowChecker.start(language: "en")
                                }
                            } label: {
                                Label(shadowChecker.isListening ? "唸完評分" : "🎤 跟讀唸", systemImage: shadowChecker.isListening ? "stop.fill" : "mic.fill")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background((shadowChecker.isListening ? Color.red : Color(hex: "#2563EB")).opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(shadowChecker.isListening ? Color.red : Color(hex: "#2563EB"))
                            }
                            .buttonStyle(.plain)

                            Button {
                                engine.toggleTargetWord(word)
                            } label: {
                                let picked = engine.isTargetWord(word.id)
                                Label(picked ? "已設目標字 ✓" : "🎯 設目標字", systemImage: picked ? "checkmark.circle.fill" : "target")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        picked ? Color.green : Color(hex: "#EA580C"),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }

                        if let score = warmupShadowScore {
                            HStack {
                                Image(systemName: score >= 75 ? "checkmark.seal.fill" : "waveform")
                                    .foregroundStyle(score >= 75 ? .green : .orange)
                                Text("跟讀準確度 \(score)%（辨識：\(shadowChecker.transcript)）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(20)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }

                Button {
                    engine.jumpToStage(.speaking)
                } label: {
                    Label("選好目標字了，進入 ② Toko 情境語音輸出", systemImage: "arrow.right.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
            }
            .padding(18)
        }
    }

    // MARK: - Stage ②: Toko Multimodal Voice / Text Chat

    private var stageTwoTokoChatView: some View {
        VStack(spacing: 0) {
            if !tutor.isConfigured {
                Button {
                    showAISettings = true
                } label: {
                    HStack {
                        Image(systemName: "key.fill")
                        Text("點此 30 秒設定免費 Gemini API Key，啟用原生 WAV 發音評分與自由對話！")
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption2)
                    }
                    .padding(11)
                    .background(Color.orange.opacity(0.16))
                    .foregroundStyle(Color(hex: "#B45309"))
                }
                .buttonStyle(.plain)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(engine.turns) { turn in
                            turnBubble(turn)
                                .id(turn.id)
                        }

                        if engine.isSendingTurn {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text(tutor.supportsNativeAudio ? "Gemini 正在聆聽你的原音並分析發音與文法…" : "AI 正在回覆與分析文法…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if let err = engine.lastError {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(10)
                                .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(16)
                }
                .onChange(of: engine.turns.count) { _, _ in
                    if let last = engine.turns.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            // Suggested reply chips + quick "③ 複習" button
            if !engine.suggestedReplies.isEmpty && !engine.isSendingTurn {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(engine.suggestedReplies, id: \.self) { hint in
                            Button {
                                Task { await engine.sendInteractiveAudioOrText(wavData: nil, textInput: hint) }
                            } label: {
                                Text("💡 \(hint)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(Color(hex: "#2563EB").opacity(0.12), in: Capsule())
                                    .foregroundStyle(Color(hex: "#2563EB"))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                }
            }

            // Bottom Composer: 🔍卡詞 + 🎤原生WAV錄音 + 文字框 + 送出 + ③複習
            VStack(spacing: 8) {
                Divider()
                HStack(spacing: 8) {
                    // 🔍 卡詞救星
                    Button {
                        showStuckWordSheet = true
                    } label: {
                        Text("🔍卡詞")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .background(Color.orange.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(Color(hex: "#B45309"))
                    }
                    .buttonStyle(.plain)

                    // Text field (also accepts mixed Chinese/English!)
                    TextField("輸入英文或夾雜中文皆可…", text: $draftInput, axis: .vertical)
                        .lineLimit(1...3)
                        .font(.subheadline)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onSubmit { submitDraftText() }

                    // 🎤 原生 WAV 說話 → ⏹ 送出
                    Button {
                        handleInteractiveMicTap()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: wavRecorder.isRecording ? "stop.fill" : "mic.fill")
                                .font(.subheadline.weight(.bold))
                            if wavRecorder.isRecording {
                                Text(String(format: "%.0fs", wavRecorder.recordingSeconds))
                                    .font(.caption2.weight(.bold))
                                    .monospacedDigit()
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(wavRecorder.isRecording ? Color.red : Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                    }
                    .disabled(engine.isSendingTurn)

                    if !draftInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button {
                            submitDraftText()
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title2)
                                .foregroundStyle(Color(hex: "#2563EB"))
                        }
                        .disabled(engine.isSendingTurn)
                    }
                }
                .padding(.horizontal, 12)

                // Quick bar to enter Stage ③ Review
                if !engine.corrections.isEmpty {
                    Button {
                        engine.jumpToStage(.review)
                    } label: {
                        Label("已收集 \(engine.corrections.count) 句 AI 母語升級句・前往 ③ 肌肉記憶快刷", systemImage: "bolt.circle.fill")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.green.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)
                }
            }
            .padding(.bottom, 10)
            .background(Color(uiColor: .systemBackground))
        }
    }

    private func turnBubble(_ turn: PlanATurnRecord) -> some View {
        VStack(alignment: turn.isPartner ? .leading : .trailing, spacing: 6) {
            if turn.isPartner {
                // Detailed Toko Feedback Card (🎙️ Pronunciation + ✅ Grammar + ✨ Native Upgrade)
                if (turn.pronunciationFeedbackZh?.isEmpty == false) || (turn.nativeUpgradeEn?.isEmpty == false) {
                    VStack(alignment: .leading, spacing: 6) {
                        if !turn.matchedTargets.isEmpty {
                            Label("🎯 目標字達成：\(turn.matchedTargets.joined(separator: ", "))（+20 XP）", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.green)
                        }
                        if let pron = turn.pronunciationFeedbackZh, !pron.isEmpty {
                            Text("🎙️ 發音回饋：\(pron)")
                                .font(.caption)
                        }
                        if let gram = turn.grammarCorrectionZh, !gram.isEmpty {
                            Text("✅ 文法修正：\(gram)")
                                .font(.caption)
                        }
                        if let upgrade = turn.nativeUpgradeEn, !upgrade.isEmpty {
                            HStack(alignment: .top, spacing: 6) {
                                Text("✨ 母語升級：\(upgrade)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color(hex: "#0F766E"))
                                Spacer()
                                Button {
                                    speech.speak(upgrade, language: "en")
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

                // AI Partner Bubble with tappable words
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Toko 對話夥伴")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        Button {
                            speech.speak(turn.textEn, language: "en", slow: false)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.caption2)
                                .foregroundStyle(Color(hex: "#EA580C"))
                        }
                        Button {
                            speech.speak(turn.textEn, language: "en", slow: true)
                        } label: {
                            Image(systemName: "tortoise.fill")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Text("・點單字查詞")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    WrapFlowLayout(spacing: 4, rowSpacing: 4) {
                        ForEach(Array(turn.textEn.split(separator: " ").enumerated()), id: \.offset) { _, token in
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

                    if !turn.textZh.isEmpty {
                        Text(turn.textZh)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                Text(turn.textEn)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(13)
                    .background(Color(hex: "#2563EB"), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: turn.isPartner ? .leading : .trailing)
    }

    private func handleInteractiveMicTap() {
        if tutor.supportsNativeAudio {
            if wavRecorder.isRecording {
                let wav = wavRecorder.stopAndFetchWavData()
                if let wav, wav.count > 2000 {
                    Task { await engine.sendInteractiveAudioOrText(wavData: wav, textInput: nil) }
                }
            } else {
                wavRecorder.startRecording(autoStopOnSilence: false, playCueBeep: true)
            }
        } else {
            // Non-Gemini provider fallback: use iPhone on-device speech recognition
            if shadowChecker.isListening {
                shadowChecker.stop()
                let text = shadowChecker.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    Task { await engine.sendInteractiveAudioOrText(wavData: nil, textInput: text) }
                }
            } else {
                shadowChecker.start(language: "en")
            }
        }
    }

    private func submitDraftText() {
        let text = draftInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draftInput = ""
        Task { await engine.sendInteractiveAudioOrText(wavData: nil, textInput: text) }
    }

    // MARK: - Stage ③: Correction Muscle Memory Fast Review

    private var stageThreeReviewView: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("③ 最後 2 分鐘｜修正句肌肉記憶快刷")
                        .font(.headline)
                    Text("把剛剛對話中 AI 幫你升級的句子大聲唸過一遍，徹底刻進口腔記憶！")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ForEach(engine.corrections) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 6) {
                            Text("❌")
                            Text(item.originalUserEn)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .strikethrough()
                        }

                        HStack(alignment: .top, spacing: 6) {
                            Text("✅")
                            Text(item.nativeUpgradeEn)
                                .font(.headline)
                                .foregroundStyle(Color(hex: "#0F766E"))
                        }

                        Text(item.reasonZh)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            Button {
                                speech.speak(item.nativeUpgradeEn, language: "en", slow: false)
                            } label: {
                                Label("正常", systemImage: "speaker.wave.2.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(Color.primary.opacity(0.07), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                speech.speak(item.nativeUpgradeEn, language: "en", slow: true)
                            } label: {
                                Label("0.75x", systemImage: "tortoise.fill")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(Color.primary.opacity(0.07), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                if shadowChecker.isListening && activeReviewShadowId == item.id {
                                    shadowChecker.stop()
                                    let eval = SentenceSpeechRecognizer.evaluateShadowing(
                                        spoken: shadowChecker.transcript,
                                        target: item.nativeUpgradeEn
                                    )
                                    engine.markReviewPracticed(id: item.id, score: eval.score)
                                    activeReviewShadowId = nil
                                } else {
                                    activeReviewShadowId = item.id
                                    shadowChecker.start(language: "en")
                                }
                            } label: {
                                let recordingThis = (shadowChecker.isListening && activeReviewShadowId == item.id)
                                Label(recordingThis ? "唸完評分" : "🎤 大聲唸", systemImage: recordingThis ? "stop.fill" : "mic.fill")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background((recordingThis ? Color.red : Color(hex: "#EA580C")).opacity(0.15), in: Capsule())
                                    .foregroundStyle(recordingThis ? Color.red : Color(hex: "#EA580C"))
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Button {
                                engine.saveCorrectionToSRS(item)
                            } label: {
                                Image(systemName: item.savedToSRS ? "star.fill" : "star")
                                    .foregroundStyle(item.savedToSRS ? Color.orange : Color.secondary)
                            }
                            .buttonStyle(.plain)
                        }

                        if let score = item.lastScore {
                            Text("跟讀評分：\(score)% ✓")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                Button {
                    engine.completePlanASession()
                } label: {
                    Label(
                        engine.sessionCompleted ? "今日方案 A 已完賽！（+30 XP）" : "大聲唸完打卡・領取 +30 XP 完賽獎勵",
                        systemImage: engine.sessionCompleted ? "checkmark.seal.fill" : "flag.checkered"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(engine.sessionCompleted ? Color.green : Color(hex: "#EA580C"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.white)
                }
            }
            .padding(18)
        }
    }
}

// MARK: - 🔍 卡詞救星 Sheet (Offline 14,796 Dictionary + Gemini 3 Idiomatic Options)

struct StuckWordRescueSheet: View {
    @Environment(\.dismiss) private var dismiss
    let scenarioTitle: String
    let onInsert: (String) -> Void

    @State private var query = ""
    @State private var offlineMatches: [VocabWord] = []
    @State private var aiSuggestions: [StuckPhraseSuggestion] = []
    @State private var isAskingAI = false
    @State private var aiError: String? = nil

    var body: some View {
        NavigationStack {
            List {
                Section("輸入卡詞的中文意思") {
                    TextField("例如：延後開會 / 換大一號 / 幫我打包", text: $query)
                        .onChange(of: query) { _, newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            offlineMatches = trimmed.isEmpty ? [] : VocabDatabase.shared.searchWords(query: trimmed, limit: 8)
                        }

                    Button {
                        askGeminiForThreeWays()
                    } label: {
                        HStack {
                            if isAskingAI {
                                ProgressView().padding(.trailing, 6)
                                Text("Gemini 產生 3 種道地英文說法中…")
                            } else {
                                Label("請免費 Gemini 給 3 種道地英文說法", systemImage: "sparkles")
                                    .fontWeight(.bold)
                            }
                        }
                    }
                    .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAskingAI)

                    if let aiError {
                        Text(aiError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                if !aiSuggestions.isEmpty {
                    Section("✨ Gemini 情境道地說法（點擊直接插入對話框）") {
                        ForEach(aiSuggestions) { sug in
                            Button {
                                onInsert(sug.english)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(sug.toneLabel)
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Color(hex: "#EA580C").opacity(0.14), in: Capsule())
                                            .foregroundStyle(Color(hex: "#EA580C"))
                                        Spacer()
                                        Text("點擊插入")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(sug.english)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(sug.usageTipZh)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }

                if !offlineMatches.isEmpty {
                    Section("📖 離線辭典秒查結果（點擊插入單字）") {
                        ForEach(offlineMatches) { word in
                            Button {
                                onInsert(word.word)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(word.word) \(word.shortPhonetic)")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(.primary)
                                        Text(word.shortMeaning)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(Color(hex: "#2563EB"))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("🔍 卡詞救星")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }

    private func askGeminiForThreeWays() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isAskingAI = true
        aiError = nil

        Task {
            do {
                aiSuggestions = try await AITutorService.shared.lookupStuckPhrase(
                    chineseQuery: trimmed,
                    scenarioTitle: scenarioTitle
                )
            } catch {
                aiError = error.localizedDescription
            }
            isAskingAI = false
        }
    }
}
