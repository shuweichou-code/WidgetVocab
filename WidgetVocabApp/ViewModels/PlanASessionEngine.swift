import Foundation
import SwiftUI
import UIKit

// MARK: - Plan A Mode, Stage & Duration Models

enum CommuteUIMode: String, CaseIterable, Identifiable {
    case driving = "開車免手持"
    case interactive = "一般互動"

    var id: String { rawValue }
    var icon: String { self == .driving ? "car.fill" : "hand.tap.fill" }
}

enum PlanAStage: Int, CaseIterable, Identifiable {
    case warmup = 1    // ① 輸入打底＋設目標字
    case speaking = 2  // ② Toko 情境語音實戰
    case review = 3    // ③ 修正句肌肉記憶快刷

    var id: Int { rawValue }

    var shortTitle: String {
        switch self {
        case .warmup: return "① 打底"
        case .speaking: return "② 實戰"
        case .review: return "③ 複習"
        }
    }

    var fullTitle: String {
        switch self {
        case .warmup: return "① 輸入打底與設目標字"
        case .speaking: return "② Toko 情境語音實戰"
        case .review: return "③ 修正句肌肉記憶快刷"
        }
    }
}

enum CommuteDurationOption: Int, CaseIterable, Identifiable {
    case min10 = 10
    case min15 = 15
    case min20 = 20
    case min30 = 30

    var id: Int { rawValue }
    var label: String { "\(rawValue) 分鐘" }

    var stageSeconds: (warmup: Int, speaking: Int, review: Int) {
        switch self {
        case .min10: return (3 * 60, 5 * 60, 2 * 60)
        case .min15: return (5 * 60, 8 * 60, 2 * 60) // User default: 15 min commute
        case .min20: return (8 * 60, 10 * 60, 2 * 60)
        case .min30: return (10 * 60, 16 * 60, 4 * 60)
        }
    }

    var totalSeconds: Int { rawValue * 60 }
}

struct PlanATopic: Identifiable, Hashable {
    let id: String
    let title: String
    let category: String
    let partnerRole: String
    let openingEn: String
    let openingZh: String
    let icon: String
    let accentHex: String

    static let presets: [PlanATopic] = [
        PlanATopic(
            id: "pa_cafe", title: "咖啡廳與餐廳點餐", category: "生活",
            partnerRole: "Friendly barista at a cozy neighborhood café",
            openingEn: "Morning! Welcome in—what can I get started for you today?",
            openingZh: "早安！歡迎光臨，今天想點些什麼呢？",
            icon: "cup.and.saucer.fill", accentHex: "#B45309"
        ),
        PlanATopic(
            id: "pa_travel", title: "機場通關與海外自由行", category: "旅遊",
            partnerRole: "Airline check-in agent and friendly traveler helper",
            openingEn: "Good afternoon! Where are you flying to today, and do you have a seat preference?",
            openingZh: "午安！您今天飛往哪裡呢？座位有偏好的位置嗎？",
            icon: "airplane.departure", accentHex: "#2563EB"
        ),
        PlanATopic(
            id: "pa_hotel", title: "飯店入住與突發應變", category: "旅遊",
            partnerRole: "Helpful boutique hotel front desk concierge",
            openingEn: "Welcome! I see your reservation here—how was your trip getting in, and do you need anything for your room?",
            openingZh: "歡迎入住！我看到您的訂房紀錄了，一路過來還順利嗎？房間有什麼特別需求嗎？",
            icon: "bed.double.fill", accentHex: "#0F766E"
        ),
        PlanATopic(
            id: "pa_interview", title: "外商面試與自我推薦", category: "職場",
            partnerRole: "Engaging hiring manager at an international tech company",
            openingEn: "Thanks for joining today! Could you briefly tell me about a recent project you're proud of?",
            openingZh: "謝謝你今天來面試！可以先簡單分享一個你最近很滿意的專案嗎？",
            icon: "briefcase.fill", accentHex: "#7C3AED"
        ),
        PlanATopic(
            id: "pa_meeting", title: "跨國會議與進度匯報", category: "商務",
            partnerRole: "Global product lead running a weekly sync",
            openingEn: "Hey, glad you could make it! How is your side of the project tracking this week?",
            openingZh: "嗨，很高興你上線開會！這週你負責的部分進度還順利嗎？",
            icon: "person.3.fill", accentHex: "#0284C7"
        ),
        PlanATopic(
            id: "pa_negotiate", title: "客戶談判與異議處理", category: "商務",
            partnerRole: "Thoughtful enterprise client negotiating timeline and budget",
            openingEn: "We love your proposal, though the timeline feels a bit tight for our team. How flexible can we be?",
            openingZh: "我們很喜歡你們的提案，不過時程對團隊來說有點緊，我們有多大的調整空間呢？",
            icon: "handshake.fill", accentHex: "#DC2626"
        ),
        PlanATopic(
            id: "pa_ielts", title: "IELTS 雅思口說實戰", category: "考試",
            partnerRole: "Supportive IELTS Speaking examiner asking Part 2 and Part 3 questions",
            openingEn: "Let's talk about daily habits. What is one small habit that has made a big difference in your life recently?",
            openingZh: "我們來聊聊日常習慣。最近有哪個小習慣為你的生活帶來了很大的改變？",
            icon: "graduationcap.fill", accentHex: "#DB2777"
        ),
        PlanATopic(
            id: "pa_smalltalk", title: "美劇日常閒聊與週末計畫", category: "生活",
            partnerRole: "Warm colleague chatting over coffee break",
            openingEn: "It's been such a busy week! Do you have any fun plans to unwind this weekend?",
            openingZh: "這週真的好忙喔！你這週末有什麼好玩的放鬆計畫嗎？",
            icon: "bubble.left.and.bubble.right.fill", accentHex: "#EA580C"
        ),
    ]
}

struct TargetWordMission: Identifiable, Hashable {
    var id: Int { word.id }
    let word: VocabWord
    var isCompleted: Bool = false
}

struct PlanATurnRecord: Identifiable {
    let id = UUID()
    let isPartner: Bool
    let textEn: String
    let textZh: String
    let pronunciationFeedbackZh: String?
    let grammarCorrectionZh: String?
    let nativeUpgradeEn: String?
    let matchedTargets: [String]
}

struct PlanACorrectionItem: Identifiable, Hashable {
    let id = UUID()
    let originalUserEn: String
    let nativeUpgradeEn: String
    let reasonZh: String
    var practiced: Bool = false
    var lastScore: Int? = nil
    var savedToSRS: Bool = false

    static let fallbackSamples: [PlanACorrectionItem] = [
        PlanACorrectionItem(
            originalUserEn: "I want to delay tomorrow's meeting.",
            nativeUpgradeEn: "Could we push tomorrow's meeting back a little?",
            reasonZh: "職場商務中用 push ... back 比 delay 更自然且委婉禮貌。"
        ),
        PlanACorrectionItem(
            originalUserEn: "I very expect to see you next week.",
            nativeUpgradeEn: "I'm really looking forward to seeing you next week.",
            reasonZh: "英文不能說 very expect，道地說法是 look forward to + V-ing。"
        ),
        PlanACorrectionItem(
            originalUserEn: "This coffee is very delicious, I want another.",
            nativeUpgradeEn: "This coffee is amazing—could I get one more to go?",
            reasonZh: "口語用 amazing / great 搭配 Could I get... 更像母語者。"
        ),
    ]
}

enum DrivingLoopStatus: Equatable {
    case idle
    case speakingPrompt
    case listening
    case thinking
    case paused
    case completed
}

// MARK: - Plan A Unified 3-Stage Session Engine

@MainActor
final class PlanASessionEngine: ObservableObject {
    // Mode & Timer
    @Published var uiMode: CommuteUIMode = .driving
    @Published var durationOption: CommuteDurationOption = .min15
    @Published var stage: PlanAStage = .warmup
    @Published var isSessionRunning: Bool = false
    @Published var elapsedSeconds: Int = 0
    @Published var drivingStatus: DrivingLoopStatus = .idle

    // Stage ① Warmup & Target Words
    @Published var warmupPool: [VocabWord] = []
    @Published var warmupIndex: Int = 0
    @Published var targetWords: [TargetWordMission] = []

    // Stage ② Toko Conversation
    @Published var selectedTopic: PlanATopic = PlanATopic.presets[0]
    @Published var turns: [PlanATurnRecord] = []
    @Published var apiHistory: [AIChatTurn] = []
    @Published var suggestedReplies: [String] = []
    @Published var isSendingTurn: Bool = false
    @Published var lastError: String? = nil

    // Stage ③ Correction Muscle Memory Review
    @Published var corrections: [PlanACorrectionItem] = []
    @Published var reviewIndex: Int = 0
    @Published var sessionCompleted: Bool = false

    // Driving cockpit display text
    @Published var drivingHeadline: String = "按下下方大按鈕開始 15 分鐘通勤實戰"
    @Published var drivingSubheadline: String = "支援藍牙車機音響與方向盤播放／上下首鍵"
    @Published var lastSpokenSentenceEn: String = ""

    // Sub-services
    let wavRecorder = WavAudioRecorder()
    let speechRecognizer = SentenceSpeechRecognizer()

    private var sessionTimer: Timer?
    private var drivingTask: Task<Void, Never>?
    private weak var appStateRef: AppState?
    private var hasAutoMovedToSpeaking = false
    private var hasAutoMovedToReview = false
    private var lastErrorWasFatalAuth = false
    private var lastAudioTransitionAt: Date = .distantPast
    private var lastSubmitTapAt: Date = .distantPast

    var currentWarmupWord: VocabWord? {
        guard warmupIndex < warmupPool.count else { return nil }
        return warmupPool[warmupIndex]
    }

    var currentReviewItem: PlanACorrectionItem? {
        guard reviewIndex < corrections.count else { return nil }
        return corrections[reviewIndex]
    }

    var remainingFormatted: String {
        let rem = max(0, durationOption.totalSeconds - elapsedSeconds)
        return String(format: "%02d:%02d", rem / 60, rem % 60)
    }

    var overallProgress: Double {
        min(1.0, Double(elapsedSeconds) / Double(max(1, durationOption.totalSeconds)))
    }

    func attach(appState: AppState) {
        self.appStateRef = appState
        if warmupPool.isEmpty {
            refreshWarmupPool()
        }
    }

    func refreshWarmupPool() {
        var candidates = VocabDatabase.shared.fetchWordsWithExamples(deckId: "phrases", limit: 15)
        let extra = VocabDatabase.shared.fetchWordsWithExamples(deckId: nil, limit: 20)
        var seen = Set(candidates.map(\.id))
        for w in extra where seen.insert(w.id).inserted {
            candidates.append(w)
        }
        if let saved = appStateRef?.savedWords {
            for w in saved.prefix(4) where !w.exampleEn.isEmpty && seen.insert(w.id).inserted {
                candidates.insert(w, at: 0)
            }
        }
        warmupPool = candidates
        warmupIndex = 0
    }

    // MARK: - Session Lifecycle

    func startSession() {
        stopEverything(resetSession: false)
        isSessionRunning = true
        sessionCompleted = false
        elapsedSeconds = 0
        hasAutoMovedToSpeaking = false
        hasAutoMovedToReview = false
        lastError = nil

        if warmupPool.isEmpty {
            refreshWarmupPool()
        }

        // Start timer
        sessionTimer?.invalidate()
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tickSessionClock()
            }
        }

        if uiMode == .driving {
            UIApplication.shared.isIdleTimerDisabled = true
            setupSteeringWheelControls()
            startDrivingLoopForCurrentStage()
        } else {
            if stage == .speaking && turns.isEmpty {
                seedOpeningConversation()
            } else if stage == .review && corrections.isEmpty {
                ensureReviewItemsExist()
            }
        }
    }

    func stopEverything(resetSession: Bool = true) {
        drivingTask?.cancel()
        drivingTask = nil
        wavRecorder.stopRecording(deliverAutoCallback: false)
        speechRecognizer.stop()
        SpeechService.shared.stop()
        UIApplication.shared.isIdleTimerDisabled = false
        CommuteRemoteController.shared.deactivate()

        if resetSession {
            sessionTimer?.invalidate()
            sessionTimer = nil
            isSessionRunning = false
            drivingStatus = .idle
        }
    }

    func switchUIMode(to mode: CommuteUIMode) {
        guard uiMode != mode else { return }
        drivingTask?.cancel()
        drivingTask = nil
        wavRecorder.stopRecording(deliverAutoCallback: false)
        speechRecognizer.stop()
        SpeechService.shared.stop()

        uiMode = mode
        if mode == .driving {
            UIApplication.shared.isIdleTimerDisabled = true
            setupSteeringWheelControls()
            if isSessionRunning {
                startDrivingLoopForCurrentStage()
            }
        } else {
            UIApplication.shared.isIdleTimerDisabled = false
            CommuteRemoteController.shared.deactivate()
            drivingStatus = .idle
            if stage == .speaking && turns.isEmpty {
                seedOpeningConversation()
            } else if stage == .review {
                ensureReviewItemsExist()
            }
        }
    }

    func selectTopic(_ topic: PlanATopic) {
        selectedTopic = topic
        turns = []
        apiHistory = []
        suggestedReplies = []
        lastError = nil
        if stage == .speaking {
            seedOpeningConversation()
        }
    }

    func setCustomTopic(title: String, partnerRole: String) {
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        let role = partnerRole.trimmingCharacters(in: .whitespacesAndNewlines)
        let custom = PlanATopic(
            id: "pa_custom_\(UUID().uuidString.prefix(6))",
            title: cleaned,
            category: "自訂",
            partnerRole: role.isEmpty ? "Friendly native English speaking partner" : role,
            openingEn: "Hi! Let's practice talking about \(cleaned). Go ahead whenever you're ready!",
            openingZh: "嗨！我們來練習聊聊「\(cleaned)」，你隨時可以開始開口！",
            icon: "sparkles",
            accentHex: "#EA580C"
        )
        selectTopic(custom)
    }

    func jumpToStage(_ newStage: PlanAStage) {
        drivingTask?.cancel()
        drivingTask = nil
        wavRecorder.stopRecording(deliverAutoCallback: false)
        speechRecognizer.stop()
        SpeechService.shared.stop()

        stage = newStage
        WavAudioRecorder.playStageChime()

        if newStage == .speaking {
            // Auto-ensure at least 2 target words if user jumped straight to Stage ②
            if targetWords.isEmpty {
                for w in warmupPool.prefix(2) {
                    targetWords.append(TargetWordMission(word: w))
                }
            }
            if turns.isEmpty {
                seedOpeningConversation()
            }
        } else if newStage == .review {
            ensureReviewItemsExist()
            reviewIndex = 0
        }

        updateNowPlayingInfo()

        if uiMode == .driving && isSessionRunning {
            startDrivingLoopForCurrentStage()
        }
    }

    private func tickSessionClock() {
        guard isSessionRunning, drivingStatus != .paused else { return }
        elapsedSeconds += 1
        let split = durationOption.stageSeconds
        if uiMode == .driving {
            if stage == .warmup && !hasAutoMovedToSpeaking && elapsedSeconds >= split.warmup {
                hasAutoMovedToSpeaking = true
                jumpToStage(.speaking)
            } else if stage == .speaking && !hasAutoMovedToReview && elapsedSeconds >= (split.warmup + split.speaking) {
                hasAutoMovedToReview = true
                jumpToStage(.review)
            }
        }
    }

    // MARK: - Target Word Management

    func toggleTargetWord(_ word: VocabWord) {
        if let idx = targetWords.firstIndex(where: { $0.word.id == word.id }) {
            targetWords.remove(at: idx)
        } else {
            if targetWords.count >= 3 {
                targetWords.removeFirst()
            }
            targetWords.append(TargetWordMission(word: word))
            WavAudioRecorder.playSuccessChime()
        }
        updateNowPlayingInfo()
    }

    func isTargetWord(_ wordId: Int) -> Bool {
        targetWords.contains(where: { $0.word.id == wordId })
    }

    func nextWarmupWord() {
        if warmupIndex + 1 < warmupPool.count {
            warmupIndex += 1
        } else {
            warmupIndex = 0
        }
    }

    // MARK: - Stage ② Conversation Handling

    func seedOpeningConversation() {
        turns = [
            PlanATurnRecord(
                isPartner: true,
                textEn: selectedTopic.openingEn,
                textZh: selectedTopic.openingZh,
                pronunciationFeedbackZh: nil,
                grammarCorrectionZh: nil,
                nativeUpgradeEn: nil,
                matchedTargets: []
            )
        ]
        apiHistory = [AIChatTurn(isUser: false, text: selectedTopic.openingEn)]
        suggestedReplies = []
        lastSpokenSentenceEn = selectedTopic.openingEn
        if uiMode == .interactive {
            SpeechService.shared.speak(selectedTopic.openingEn, language: "en")
        }
    }

    func sendInteractiveAudioOrText(wavData: Data?, textInput: String?) async {
        guard !isSendingTurn else { return }
        isSendingTurn = true
        lastError = nil
        lastErrorWasFatalAuth = false
        defer { isSendingTurn = false }

        let targetStrings = targetWords.map { $0.word.word }
        let historySnapshot = apiHistory

        // Show placeholder user bubble if text is already known
        let optimisticText = textInput?.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let response = try await AITutorService.shared.sendPlanATurn(
                scenarioTitle: selectedTopic.title,
                partnerRole: selectedTopic.partnerRole,
                targetWords: targetStrings,
                history: historySnapshot,
                wavData: wavData,
                textInput: optimisticText
            )

            let userLine = response.heardTranscript.isEmpty ? (optimisticText ?? "（語音訊息）") : response.heardTranscript

            // Detect used target words (both AI-detected & morphological local check)
            let newlyHit = evaluateTargetWordHits(transcript: userLine, aiReported: response.usedTargetWords)

            // Append user bubble + AI partner bubble
            turns.append(PlanATurnRecord(
                isPartner: false,
                textEn: userLine,
                textZh: "",
                pronunciationFeedbackZh: nil,
                grammarCorrectionZh: nil,
                nativeUpgradeEn: nil,
                matchedTargets: newlyHit
            ))

            turns.append(PlanATurnRecord(
                isPartner: true,
                textEn: response.partnerReplyEn,
                textZh: response.partnerReplyZh,
                pronunciationFeedbackZh: response.pronunciationFeedbackZh,
                grammarCorrectionZh: response.grammarCorrectionZh,
                nativeUpgradeEn: response.nativeUpgradeEn,
                matchedTargets: newlyHit
            ))

            apiHistory.append(AIChatTurn(isUser: true, text: userLine))
            apiHistory.append(AIChatTurn(isUser: false, text: response.partnerReplyEn))
            suggestedReplies = response.suggestedReplies
            lastSpokenSentenceEn = response.partnerReplyEn

            appStateRef?.awardXP(25, skill: .speaking)

            // Auto-collect upgraded sentence for Stage ③ Review & Mistake Notebook!
            let upgrade = response.nativeUpgradeEn.trimmingCharacters(in: .whitespacesAndNewlines)
            if !upgrade.isEmpty && upgrade.lowercased() != userLine.lowercased() {
                let reason = [response.grammarCorrectionZh, response.pronunciationFeedbackZh]
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                let item = PlanACorrectionItem(
                    originalUserEn: userLine,
                    nativeUpgradeEn: upgrade,
                    reasonZh: reason.isEmpty ? "AI 幫你升級成更道地的母語表達" : reason
                )
                corrections.insert(item, at: 0)
                if corrections.count > 5 {
                    corrections = Array(corrections.prefix(5))
                }
            }

            if uiMode == .interactive {
                SpeechService.shared.speak(response.partnerReplyEn, language: "en")
            }
        } catch is CancellationError {
            return
        } catch let urlErr as URLError where urlErr.code == .cancelled {
            return
        } catch let tutorErr as AITutorError {
            lastErrorWasFatalAuth = tutorErr.isFatalAuthError
            lastError = tutorErr.localizedDescription
        } catch {
            lastErrorWasFatalAuth = false
            lastError = error.localizedDescription
        }
    }

    private func evaluateTargetWordHits(transcript: String, aiReported: [String]) -> [String] {
        let lowerTranscript = transcript.lowercased()
        let aiLower = Set(aiReported.map { $0.lowercased() })
        var newlyCompleted: [String] = []

        for idx in targetWords.indices where !targetWords[idx].isCompleted {
            let target = targetWords[idx].word.word.lowercased()
            let stem = target.count >= 5 && target.hasSuffix("e") ? String(target.dropLast()) : target
            let hitByText = lowerTranscript.contains(target) || (stem.count >= 4 && lowerTranscript.contains(stem))
            let hitByAI = aiLower.contains(where: { $0.contains(target) || target.contains($0) })

            if hitByText || hitByAI {
                targetWords[idx].isCompleted = true
                newlyCompleted.append(targetWords[idx].word.word)
                WavAudioRecorder.playSuccessChime()
                appStateRef?.awardXP(20, skill: .vocab)
            }
        }
        if !newlyCompleted.isEmpty {
            updateNowPlayingInfo()
        }
        return newlyCompleted
    }

    // MARK: - Stage ③ Review & Save to SRS

    func ensureReviewItemsExist() {
        if corrections.isEmpty {
            corrections = PlanACorrectionItem.fallbackSamples
        }
    }

    func saveCorrectionToSRS(_ item: PlanACorrectionItem) {
        guard let appState = appStateRef else { return }
        let deckName = "通勤 AI 升級句"
        let deckId: String
        if let existing = appState.customDecks.first(where: { $0.name == deckName }) {
            deckId = existing.id
        } else {
            let created = appState.createCustomDeck(
                name: deckName,
                subtitle: "方案 A 通勤實戰自動收集的母語升級句",
                language: "en",
                accentHex: "#EA580C"
            )
            deckId = created.id
        }

        appState.addWord(
            toCustomDeck: deckId,
            word: item.nativeUpgradeEn,
            phonetic: "通勤升級句",
            meaning: item.reasonZh,
            example: "原句：\(item.originalUserEn)"
        )
        appState.recordMistake(
            id: "plana_\(item.id.uuidString.prefix(8))",
            category: .grammar,
            prompt: item.originalUserEn,
            promptZh: "通勤口說母語升級",
            correctAnswer: item.nativeUpgradeEn,
            wrongAnswer: item.originalUserEn,
            explanationZh: item.reasonZh
        )

        if let idx = corrections.firstIndex(where: { $0.id == item.id }) {
            corrections[idx].savedToSRS = true
        }
    }

    func markReviewPracticed(id: UUID, score: Int? = nil) {
        if let idx = corrections.firstIndex(where: { $0.id == id }) {
            corrections[idx].practiced = true
            corrections[idx].lastScore = score
        }
    }

    func completePlanASession() {
        guard !sessionCompleted else { return }
        sessionCompleted = true
        WavAudioRecorder.playStageChime()
        appStateRef?.awardXP(30, skill: .speaking)
        // Auto-save any unsaved upgraded sentences so driver doesn't need to tap while driving!
        for item in corrections where !item.savedToSRS {
            saveCorrectionToSRS(item)
        }
        drivingStatus = .completed
        drivingHeadline = "今日通勤實戰完賽！+30 XP"
        drivingSubheadline = "所有升級句已自動存入「通勤 AI 升級句」生字卡與錯題本"
    }

    // MARK: - 🚗 Driving Hands-Free Auto Loop & Steering Wheel Controls

    private func setupSteeringWheelControls() {
        CommuteRemoteController.shared.activate(
            title: "\(stage.shortTitle) · \(selectedTopic.title)",
            subtitle: targetSummaryText,
            onToggle: { [weak self] in
                self?.handleDrivingPrimaryTap()
            },
            onPlay: { [weak self] in
                self?.handleBluetoothPlayCommand()
            },
            onPause: { [weak self] in
                self?.handleBluetoothPauseCommand()
            },
            onNext: { [weak self] in
                self?.handleDrivingNextAction()
            },
            onPrevious: { [weak self] in
                self?.handleDrivingSlowRepeat()
            }
        )
    }

    private func handleBluetoothPlayCommand() {
        // Play command should ONLY start or resume — never pause an already-active conversation!
        if !isSessionRunning {
            startSession()
        } else if drivingStatus == .paused {
            drivingStatus = .idle
            startDrivingLoopForCurrentStage()
        } else if drivingStatus == .completed {
            startSession()
        }
    }

    private func handleBluetoothPauseCommand() {
        // Car Bluetooth head units frequently emit an automatic AVRCP pauseCommand
        // when switching between HFP mic recording and A2DP TTS playback.
        // Ignore spurious pause events right after audio transitions or during AI analysis.
        guard isSessionRunning else { return }
        if drivingStatus == .thinking {
            return
        }
        if Date().timeIntervalSince(lastAudioTransitionAt) < 3.0 {
            return
        }
        if drivingStatus == .speakingPrompt || drivingStatus == .listening {
            pauseDrivingSession()
        }
    }

    private func pauseDrivingSession() {
        drivingTask?.cancel()
        drivingTask = nil
        SpeechService.shared.stop()
        wavRecorder.stopRecording(deliverAutoCallback: false)
        drivingStatus = .paused
        drivingHeadline = "已暫停通勤練習"
        drivingSubheadline = "點螢幕下方任一處或按方向盤播放鍵即可繼續"
    }

    private var targetSummaryText: String {
        if targetWords.isEmpty { return "方案 A 通勤模式" }
        return targetWords.map { ($0.isCompleted ? "✓" : "○") + $0.word.word }.joined(separator: " ")
    }

    private func updateNowPlayingInfo() {
        guard uiMode == .driving else { return }
        CommuteRemoteController.shared.updateNowPlaying(
            title: "\(stage.shortTitle) · \(selectedTopic.title)",
            subtitle: targetSummaryText
        )
    }

    /// Single Giant Blind-Tap Button (and Steering Wheel Toggle Play/Pause button) handler.
    func handleDrivingPrimaryTap() {
        if !isSessionRunning {
            startSession()
            return
        }

        switch drivingStatus {
        case .listening:
            // Driver tapped early -> finish recording & submit right away!
            lastSubmitTapAt = Date()
            lastAudioTransitionAt = Date()
            wavRecorder.stopRecording(deliverAutoCallback: true)
        case .paused:
            drivingStatus = .idle
            startDrivingLoopForCurrentStage()
        case .completed:
            startSession()
        case .thinking:
            // Ignore accidental double-tap immediately after tapping to submit recording
            if Date().timeIntervalSince(lastSubmitTapAt) < 1.8 {
                return
            }
            pauseDrivingSession()
        case .speakingPrompt, .idle:
            pauseDrivingSession()
        }
    }

    func handleDrivingNextAction() {
        switch stage {
        case .warmup:
            if targetWords.count >= 2 {
                jumpToStage(.speaking)
            } else {
                nextWarmupWord()
                if uiMode == .driving && isSessionRunning {
                    startDrivingLoopForCurrentStage()
                }
            }
        case .speaking:
            jumpToStage(.review)
        case .review:
            if reviewIndex + 1 < corrections.count {
                reviewIndex += 1
                if uiMode == .driving && isSessionRunning {
                    startDrivingLoopForCurrentStage()
                }
            } else {
                completePlanASession()
            }
        }
    }

    func handleDrivingSlowRepeat() {
        guard !lastSpokenSentenceEn.isEmpty else { return }
        SpeechService.shared.speak(lastSpokenSentenceEn, language: "en", slow: true)
    }

    private func startDrivingLoopForCurrentStage() {
        drivingTask?.cancel()
        drivingTask = Task { @MainActor [weak self] in
            guard let self else { return }
            switch self.stage {
            case .warmup:
                await self.runDrivingWarmupLoop()
            case .speaking:
                await self.runDrivingSpeakingLoop()
            case .review:
                await self.runDrivingReviewLoop()
            }
        }
    }

    private func runDrivingWarmupLoop() async {
        drivingStatus = .speakingPrompt
        drivingHeadline = "階段 ① 打底：挑選今日 2 個目標字"
        drivingSubheadline = "聽完例句，聽到提示音後大聲跟讀一次"
        lastAudioTransitionAt = Date()
        await SpeechService.shared.speakAsync("第一階段打底開始。我會唸出兩個實用表達，請在提示音後大聲跟我唸一次。", language: "zh")

        while !Task.isCancelled && stage == .warmup && targetWords.count < 2 {
            guard let word = currentWarmupWord else { break }
            drivingStatus = .speakingPrompt
            drivingHeadline = word.word
            drivingSubheadline = "\(word.shortMeaning)\n\(word.exampleEn)"
            lastSpokenSentenceEn = word.exampleEn.isEmpty ? word.word : word.exampleEn

            lastAudioTransitionAt = Date()
            await SpeechService.shared.speakAsync(word.word, language: "en", slow: false)
            if Task.isCancelled { return }
            await SpeechService.shared.speakAsync(word.shortMeaning, language: "zh")
            if Task.isCancelled { return }
            if !word.exampleEn.isEmpty {
                await SpeechService.shared.speakAsync(word.exampleEn, language: "en", slow: false)
                if Task.isCancelled { return }
            }

            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }

            // Record quick shadow repeat with VAD
            drivingStatus = .listening
            drivingSubheadline = "🎤 請大聲跟讀：「\(word.word)」"
            lastAudioTransitionAt = Date()
            _ = await captureAudioWithVAD()
            lastAudioTransitionAt = Date()
            if Task.isCancelled { return }

            if !isTargetWord(word.id) {
                targetWords.append(TargetWordMission(word: word))
                WavAudioRecorder.playSuccessChime()
                appStateRef?.awardXP(10, skill: .vocab)
            }
            updateNowPlayingInfo()

            try? await Task.sleep(nanoseconds: 200_000_000)
            if Task.isCancelled { return }
            await SpeechService.shared.speakAsync("很好！已將 \(word.word) 設為今日目標字。", language: "zh")
            nextWarmupWord()
        }

        if !Task.isCancelled && stage == .warmup {
            await SpeechService.shared.speakAsync("兩個目標字都鎖定好了！現在進入第二階段，開始實戰英文對話。", language: "zh")
            jumpToStage(.speaking)
        }
    }

    private func runDrivingSpeakingLoop() async {
        if turns.isEmpty {
            seedOpeningConversation()
        }
        guard AITutorService.shared.isConfigured else {
            drivingStatus = .paused
            drivingHeadline = "請先設定免費 Gemini API Key"
            drivingSubheadline = "停好車後至「進度 → 免費 AI 助教設定」貼上免費 Key 即可開聊"
            await SpeechService.shared.speakAsync("尚未設定免費 Gemini 金鑰，請停好車後到進度頁完成設定。", language: "zh")
            return
        }

        // Speak the latest partner line on entry so driver knows what to answer
        if let lastPartner = turns.last(where: { $0.isPartner }) {
            drivingStatus = .speakingPrompt
            drivingHeadline = lastPartner.textEn
            drivingSubheadline = lastPartner.textZh
            lastSpokenSentenceEn = lastPartner.textEn
            lastAudioTransitionAt = Date()
            await SpeechService.shared.speakAsync(lastPartner.textEn, language: "en")
            if Task.isCancelled { return }
        }

        var consecutiveErrors = 0

        while !Task.isCancelled && stage == .speaking {
            // Brief settle pause so car speakers finish echoing before opening mic
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }

            // Listen for driver's reply with adaptive car-cabin silence detection (VAD)
            drivingStatus = .listening
            drivingSubheadline = "🎤 請直接開口回覆（卡詞可以直接夾雜中文！講完停頓約 1.6 秒自動送出）"
            lastAudioTransitionAt = Date()

            let wavData = await captureAudioWithVAD()
            lastAudioTransitionAt = Date()
            if Task.isCancelled { return }

            guard let wavData, wavData.count > 4000 else {
                drivingStatus = .speakingPrompt
                drivingSubheadline = "沒聽到聲音，等你準備好直接開口就可以囉"
                lastAudioTransitionAt = Date()
                await SpeechService.shared.speakAsync("沒關係，準備好直接說就可以。", language: "zh")
                continue
            }

            drivingStatus = .thinking
            drivingHeadline = "AI 教練聆聽與分析中…"
            drivingSubheadline = "正在評估你的發音、文法與目標字達成"

            await sendInteractiveAudioOrText(wavData: wavData, textInput: nil)
            if Task.isCancelled { return }

            if let err = lastError {
                // Only pause permanently for invalid/missing API Key
                if lastErrorWasFatalAuth {
                    drivingStatus = .paused
                    drivingHeadline = "API Key 設定異常"
                    drivingSubheadline = err
                    lastAudioTransitionAt = Date()
                    await SpeechService.shared.speakAsync("API 金鑰好像有問題，已先為你暫停，停好車後再檢查設定。", language: "zh")
                    return
                }

                consecutiveErrors += 1
                if consecutiveErrors >= 4 {
                    drivingStatus = .paused
                    drivingHeadline = "網路訊號持續中斷"
                    drivingSubheadline = err
                    lastAudioTransitionAt = Date()
                    await SpeechService.shared.speakAsync("目前網路訊號持續不通，已先為你暫停，有訊號時點一下就能繼續。", language: "zh")
                    return
                }

                // Self-healing hands-free recovery: announce gently & loop right back to listening!
                drivingStatus = .speakingPrompt
                drivingHeadline = "訊號稍微不穩，自動重試中"
                drivingSubheadline = err
                lastAudioTransitionAt = Date()
                await SpeechService.shared.speakAsync("剛剛訊號稍微不穩，沒關係，請再說一次。", language: "zh")
                continue
            }

            consecutiveErrors = 0

            // Brief settle pause before playback so Bluetooth transitions smoothly
            try? await Task.sleep(nanoseconds: 200_000_000)
            if Task.isCancelled { return }

            if let latest = turns.last(where: { $0.isPartner }) {
                drivingStatus = .speakingPrompt
                lastAudioTransitionAt = Date()

                if !latest.matchedTargets.isEmpty {
                    let hit = latest.matchedTargets.joined(separator: "、")
                    await SpeechService.shared.speakAsync("太棒了！你成功用出目標字 \(hit)，獲得二十分！", language: "zh")
                    if Task.isCancelled { return }
                }

                // Speak concise native upgrade tip before continuing the roleplay
                if let upgrade = latest.nativeUpgradeEn?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !upgrade.isEmpty,
                   upgrade.lowercased() != latest.textEn.lowercased() {
                    drivingHeadline = "✨ \(upgrade)"
                    drivingSubheadline = latest.grammarCorrectionZh ?? ""
                    await SpeechService.shared.speakAsync("更道地的說法是：", language: "zh")
                    if Task.isCancelled { return }
                    await SpeechService.shared.speakAsync(upgrade, language: "en", slow: false)
                    if Task.isCancelled { return }
                }

                drivingHeadline = latest.textEn
                drivingSubheadline = latest.textZh
                lastSpokenSentenceEn = latest.textEn
                lastAudioTransitionAt = Date()
                await SpeechService.shared.speakAsync(latest.textEn, language: "en", slow: false)
                if Task.isCancelled { return }
            }
        }
    }

    private func runDrivingReviewLoop() async {
        ensureReviewItemsExist()
        drivingStatus = .speakingPrompt
        drivingHeadline = "階段 ③ 最後 2 分鐘肌肉記憶快刷"
        drivingSubheadline = "聽完母語升級句，跟著大聲唸一次"
        lastAudioTransitionAt = Date()
        await SpeechService.shared.speakAsync("進入最後兩分鐘，修正句肌肉記憶快刷！請大聲跟我複誦剛剛升級的句子。", language: "zh")

        for idx in corrections.indices {
            if Task.isCancelled || stage != .review { return }
            reviewIndex = idx
            let item = corrections[idx]

            drivingStatus = .speakingPrompt
            drivingHeadline = "✅ \(item.nativeUpgradeEn)"
            drivingSubheadline = "❌ 原句：\(item.originalUserEn)\n\(item.reasonZh)"
            lastSpokenSentenceEn = item.nativeUpgradeEn

            lastAudioTransitionAt = Date()
            await SpeechService.shared.speakAsync("更自然的說法是：", language: "zh")
            if Task.isCancelled { return }
            await SpeechService.shared.speakAsync(item.nativeUpgradeEn, language: "en", slow: false)
            if Task.isCancelled { return }

            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }

            drivingStatus = .listening
            drivingSubheadline = "🎤 請大聲跟讀一次！"
            lastAudioTransitionAt = Date()
            _ = await captureAudioWithVAD()
            lastAudioTransitionAt = Date()
            if Task.isCancelled { return }

            markReviewPracticed(id: item.id, score: 90)
            WavAudioRecorder.playSuccessChime()
        }

        if !Task.isCancelled && stage == .review {
            completePlanASession()
            await SpeechService.shared.speakAsync("恭喜完成今日通勤實戰！獲得三十分完賽獎勵，所有升級句都已經自動存進你的生字卡了。祝你行車平安！", language: "zh")
        }
    }

    private func captureAudioWithVAD() async -> Data? {
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                var resumed = false
                if Task.isCancelled {
                    continuation.resume(returning: nil)
                    return
                }
                wavRecorder.startRecording(autoStopOnSilence: true, playCueBeep: true) { data in
                    guard !resumed else { return }
                    resumed = true
                    continuation.resume(returning: data)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.wavRecorder.stopRecording(deliverAutoCallback: false)
            }
        }
    }
}
