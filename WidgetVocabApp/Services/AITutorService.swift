import Foundation

enum AIProvider: String, CaseIterable, Codable, Identifiable, Sendable {
    case gemini
    case openrouter
    case groq
    case openai

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gemini: return "Google Gemini（免費・推薦）"
        case .openrouter: return "OpenRouter（免費模型路由）"
        case .groq: return "Groq Cloud（免費極速）"
        case .openai: return "OpenAI（付費輕量）"
        }
    }

    var shortBadge: String {
        switch self {
        case .gemini: return "Gemini 免費"
        case .openrouter: return "OpenRouter 免費"
        case .groq: return "Groq 免費"
        case .openai: return "OpenAI"
        }
    }

    var isFreeNoCard: Bool {
        self != .openai
    }

    var defaultModel: String {
        switch self {
        case .gemini: return "gemini-3.5-flash-lite"
        case .openrouter: return "openrouter/free"
        case .groq: return "llama-3.3-70b-versatile"
        case .openai: return "gpt-4o-mini"
        }
    }

    var suggestedModels: [String] {
        switch self {
        case .gemini:
            return ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-3.6-flash", "gemini-2.5-flash-lite", "gemini-4-hydrogen"]
        case .openrouter:
            return ["openrouter/free"]
        case .groq:
            return ["llama-3.3-70b-versatile", "llama-3.1-8b-instant"]
        case .openai:
            return ["gpt-4o-mini", "gpt-4.1-mini"]
        }
    }

    var keySignupURL: URL {
        switch self {
        case .gemini: return URL(string: "https://aistudio.google.com/apikey")!
        case .openrouter: return URL(string: "https://openrouter.ai/keys")!
        case .groq: return URL(string: "https://console.groq.com/keys")!
        case .openai: return URL(string: "https://platform.openai.com/api-keys")!
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .gemini: return "AIzaSy..."
        case .openrouter: return "sk-or-v1-..."
        case .groq: return "gsk_..."
        case .openai: return "sk-..."
        }
    }
}

struct AIChatTurn: Identifiable, Hashable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

struct AIRoleplayResponse: Codable {
    let partnerReplyEn: String
    let partnerReplyZh: String
    let grammarFeedbackZh: String
    let betterWayToSayEn: String
    let suggestedReplies: [String]
}

struct PlanATokoResponse: Codable {
    let heardTranscript: String
    let pronunciationFeedbackZh: String
    let grammarCorrectionZh: String
    let nativeUpgradeEn: String
    let shouldSaveForReview: Bool
    let partnerReplyEn: String
    let partnerReplyZh: String
    let usedTargetWords: [String]
    let suggestedReplies: [String]
}

struct StuckPhraseSuggestion: Identifiable, Codable, Hashable {
    var id: String { english }
    let english: String
    let toneLabel: String
    let usageTipZh: String
}

enum AITutorError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case httpError(code: Int, message: String)
    case emptyResponse

    /// Only true when retrying cannot help without user changing API key/settings.
    var isFatalAuthError: Bool {
        switch self {
        case .missingAPIKey:
            return true
        case .httpError(let code, _):
            return code == 401 || code == 403
        default:
            return false
        }
    }

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "尚未設定 API Key。請先點右上角「AI 設定」貼上免費的 Google Gemini API Key。"
        case .invalidURL:
            return "API 網址格式錯誤。"
        case .httpError(let code, let message):
            if code == 401 || code == 403 {
                return "API Key 無效或權限不足（HTTP \(code)），請確認 Key 是否複製完整。"
            } else if code == 429 {
                return "免費額度短時間內請求太頻繁（HTTP 429），稍等幾秒再試一次即可。"
            }
            return "連線失敗（HTTP \(code)）：\(message)"
        case .emptyResponse:
            return "AI 沒有回傳內容，請再試一次。"
        }
    }
}

/// Multi-provider AI Tutor client with zero external dependencies.
/// Defaults to Google Gemini Free Tier with automatic model fallback so free users
/// never hit broken model names or pay a cent.
@MainActor
final class AITutorService: ObservableObject {
    static let shared = AITutorService()

    @Published var provider: AIProvider {
        didSet {
            UserDefaults.standard.set(provider.rawValue, forKey: Keys.provider)
            if !provider.suggestedModels.contains(modelName) && modelName.isEmpty {
                modelName = provider.defaultModel
            }
            apiKey = KeychainStore.read(forKey: keyAccount(for: provider))
        }
    }

    @Published var modelName: String {
        didSet {
            UserDefaults.standard.set(modelName, forKey: Keys.modelPrefix + provider.rawValue)
        }
    }

    @Published var apiKey: String = ""

    private enum Keys {
        static let provider = "ai_tutor_provider"
        static let modelPrefix = "ai_tutor_model_"
    }

    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private init() {
        let raw = UserDefaults.standard.string(forKey: Keys.provider) ?? AIProvider.gemini.rawValue
        let initialProvider = AIProvider(rawValue: raw) ?? .gemini
        self.provider = initialProvider
        self.modelName = UserDefaults.standard.string(forKey: Keys.modelPrefix + initialProvider.rawValue)
            ?? initialProvider.defaultModel
        self.apiKey = KeychainStore.read(forKey: keyAccount(for: initialProvider))
    }

    func saveConfiguration(provider: AIProvider, apiKey: String, modelName: String) {
        self.provider = provider
        let cleanedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedModel = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalModel = cleanedModel.isEmpty ? provider.defaultModel : cleanedModel

        KeychainStore.save(cleanedKey, forKey: keyAccount(for: provider))
        UserDefaults.standard.set(finalModel, forKey: Keys.modelPrefix + provider.rawValue)
        self.apiKey = cleanedKey
        self.modelName = finalModel
    }

    func clearCurrentKey() {
        KeychainStore.delete(forKey: keyAccount(for: provider))
        self.apiKey = ""
    }

    func switchProvider(_ newProvider: AIProvider) {
        self.provider = newProvider
        self.modelName = UserDefaults.standard.string(forKey: Keys.modelPrefix + newProvider.rawValue)
            ?? newProvider.defaultModel
        self.apiKey = KeychainStore.read(forKey: keyAccount(for: newProvider))
    }

    private func keyAccount(for provider: AIProvider) -> String {
        "api_key_\(provider.rawValue)"
    }

    // MARK: - High-Level Epop AI Tutor Features

    func testConnection() async throws -> String {
        let reply = try await sendChat(
            systemPrompt: "You are a helpful English tutor. Reply in one short friendly Traditional Chinese sentence confirming the connection works.",
            messages: [AIChatTurn(isUser: true, text: "測試連線，請用一句繁體中文打招呼。")]
        )
        return reply.text
    }

    func askTutor(contextPrompt: String, history: [AIChatTurn], question: String) async throws -> String {
        let system = """
        你是一位親切、專業、像 Epop 一樣善於講解道地英文語感的一對一英文家教。
        請一律使用「台灣繁體中文」解釋，搭配自然道地的英文例句。
        回答重點清晰、簡潔易讀（善用項目符號，不要太長篇大論），若有易混淆近義字請一併對比。

        【目前學習內容】
        \(contextPrompt)
        """
        var msgs = history
        msgs.append(AIChatTurn(isUser: true, text: question))
        let result = try await sendChat(systemPrompt: system, messages: msgs)
        return result.text
    }

    func roleplayTurn(
        scenarioTitle: String,
        partnerRole: String,
        history: [AIChatTurn],
        userMessage: String
    ) async throws -> AIRoleplayResponse {
        let system = """
        You are roleplaying a realistic English conversation with a Taiwanese learner.
        Scenario: \(scenarioTitle)
        Your role: \(partnerRole)

        Respond ONLY with a valid JSON object (no markdown fences, no extra text) with these exact keys:
        {
          "partnerReplyEn": "Your natural, concise 1-2 sentence reply in English to keep the conversation going.",
          "partnerReplyZh": "Natural Traditional Chinese translation of partnerReplyEn.",
          "grammarFeedbackZh": "Brief, encouraging feedback in Taiwan Traditional Chinese on the learner's last English message (mention grammar/wording fixes if any, or praise what sounded natural).",
          "betterWayToSayEn": "One even more natural native English way to express what the learner just tried to say.",
          "suggestedReplies": ["Short natural next reply option 1 in English", "Short natural next reply option 2 in English"]
        }
        """

        var msgs = history
        msgs.append(AIChatTurn(isUser: true, text: userMessage))
        let raw = try await sendChat(systemPrompt: system, messages: msgs).text
        return parseRoleplayJSON(raw)
    }

    private func parseRoleplayJSON(_ raw: String) -> AIRoleplayResponse {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            if let firstNewline = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: firstNewline)...])
            }
            if cleaned.hasSuffix("```") {
                cleaned = String(cleaned.dropLast(3))
            }
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            let jsonSlice = String(cleaned[start...end])
            if let data = jsonSlice.data(using: .utf8),
               let decoded = try? JSONDecoder().decode(AIRoleplayResponse.self, from: data) {
                return decoded
            }
        }
        // Graceful fallback if a model outputs plain text
        return AIRoleplayResponse(
            partnerReplyEn: cleaned,
            partnerReplyZh: "",
            grammarFeedbackZh: "很棒的表達！繼續往下聊吧。",
            betterWayToSayEn: "",
            suggestedReplies: ["Could you tell me more about that?", "Sounds great, thank you!"]
        )
    }

    // MARK: - Plan A (Toko Multimodal Audio + Stuck-Word Rescue)

    var supportsNativeAudio: Bool {
        provider == .gemini
    }

    func sendPlanATurn(
        scenarioTitle: String,
        partnerRole: String,
        targetWords: [String],
        history: [AIChatTurn],
        wavData: Data?,
        textInput: String?
    ) async throws -> PlanATokoResponse {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw AITutorError.missingAPIKey }

        let targetList = targetWords.isEmpty ? "None" : targetWords.joined(separator: ", ")
        let system = """
        You are Toko, an encouraging 1-on-1 spoken English coach roleplaying with a Taiwanese commuter.
        Scenario: \(scenarioTitle)
        Your role: \(partnerRole)
        Today's Target Words/Phrases to encourage: [\(targetList)]

        Rules:
        1. The learner may speak English, OR mix Traditional Chinese when stuck on a word (e.g. "I want to 延後 tomorrow's meeting"). Understand the Chinese naturally, gently teach the natural English expression in nativeUpgradeEn & grammarCorrectionZh, and keep the conversation flowing!
        2. Check if the learner used any of Today's Target Words (including inflections like past tense, plural, -ing) and list matched base words in usedTargetWords.
        3. Keep partnerReplyEn short (1-2 spoken sentences) so it's easy to listen to while driving, and occasionally weave in one unused target word naturally.
        4. Respond ONLY with a valid JSON object (no markdown fences, no extra prose):
        {
          "heardTranscript": "Exact transcript of what the learner said (preserve mixed zh/en if spoken).",
          "pronunciationFeedbackZh": "Brief Taiwan Traditional Chinese note on pronunciation, clarity, or rhythm (if audio was provided; if text-only, give brief speaking/intonation tip).",
          "grammarCorrectionZh": "Brief Taiwan Traditional Chinese grammar or word-choice correction (or warm praise if already natural).",
          "nativeUpgradeEn": "One crisp, natural native English sentence upgrading what the learner just tried to say.",
          "shouldSaveForReview": true,
          "partnerReplyEn": "Your 1-2 sentence spoken English reply continuing the roleplay.",
          "partnerReplyZh": "Traditional Chinese translation of partnerReplyEn.",
          "usedTargetWords": ["matched target word if any"],
          "suggestedReplies": ["Short natural reply hint 1", "Short natural reply hint 2"]
        }
        """

        let raw: String
        var resolvedFallbackText = (textInput ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        if provider == .gemini, let wavData, !wavData.isEmpty {
            let promptText = "Listen to the learner's attached audio reply in this roleplay and respond strictly with the JSON schema."
            do {
                raw = try await sendGeminiWithFallback(
                    apiKey: key,
                    systemPrompt: system,
                    messages: history,
                    attachedWavData: wavData,
                    attachedPromptText: promptText
                ).text
            } catch let err as AITutorError where !err.isFatalAuthError {
                // If multimodal WAV failed (e.g. model rejected audio), try on-device transcription fallback before failing
                if resolvedFallbackText.isEmpty, let stt = await SentenceSpeechRecognizer.transcribeWavData(wavData, language: "en") {
                    resolvedFallbackText = stt
                    var msgs = history
                    msgs.append(AIChatTurn(isUser: true, text: stt))
                    raw = try await sendChat(systemPrompt: system, messages: msgs).text
                } else {
                    throw err
                }
            }
        } else {
            if resolvedFallbackText.isEmpty, let wavData, !wavData.isEmpty {
                resolvedFallbackText = await SentenceSpeechRecognizer.transcribeWavData(wavData, language: "en") ?? ""
            }
            guard !resolvedFallbackText.isEmpty else { throw AITutorError.emptyResponse }
            var msgs = history
            msgs.append(AIChatTurn(isUser: true, text: resolvedFallbackText))
            raw = try await sendChat(systemPrompt: system, messages: msgs).text
        }

        return parsePlanAJSON(raw, fallbackTranscript: resolvedFallbackText)
    }

    func lookupStuckPhrase(chineseQuery: String, scenarioTitle: String) async throws -> [StuckPhraseSuggestion] {
        let system = """
        You are an English speaking coach for Taiwanese learners.
        Current conversation scenario: \(scenarioTitle).
        The user is stuck and typed a Chinese phrase they want to say in English.
        Return ONLY a valid JSON array of exactly 3 natural English options (no markdown fences):
        [
          {"english": "Natural casual option", "toneLabel": "口語自然", "usageTipZh": "簡短繁中用法提示"},
          {"english": "Polite / workplace option", "toneLabel": "禮貌專業", "usageTipZh": "簡短繁中用法提示"},
          {"english": "Native idiomatic option", "toneLabel": "母語道地", "usageTipZh": "簡短繁中用法提示"}
        ]
        """
        let raw = try await sendChat(
            systemPrompt: system,
            messages: [AIChatTurn(isUser: true, text: "我想用英文說：\(chineseQuery)")]
        ).text

        let cleaned = stripMarkdownFences(raw)
        if let start = cleaned.firstIndex(of: "["), let end = cleaned.lastIndex(of: "]"),
           let data = String(cleaned[start...end]).data(using: .utf8),
           let decoded = try? JSONDecoder().decode([StuckPhraseSuggestion].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        return [
            StuckPhraseSuggestion(english: cleaned, toneLabel: "AI 建議", usageTipZh: "可直接點擊插入對話框")
        ]
    }

    private func stripMarkdownFences(_ raw: String) -> String {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            if let firstNewline = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: firstNewline)...])
            }
            if cleaned.hasSuffix("```") {
                cleaned = String(cleaned.dropLast(3))
            }
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func parsePlanAJSON(_ raw: String, fallbackTranscript: String) -> PlanATokoResponse {
        let cleaned = stripMarkdownFences(raw)
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}"),
           let data = String(cleaned[start...end]).data(using: .utf8),
           let decoded = try? JSONDecoder().decode(PlanATokoResponse.self, from: data) {
            return decoded
        }
        return PlanATokoResponse(
            heardTranscript: fallbackTranscript.isEmpty ? "（語音輸入）" : fallbackTranscript,
            pronunciationFeedbackZh: "語速自然，繼續大聲開口練習！",
            grammarCorrectionZh: "表達清楚！",
            nativeUpgradeEn: fallbackTranscript,
            shouldSaveForReview: false,
            partnerReplyEn: cleaned,
            partnerReplyZh: "",
            usedTargetWords: [],
            suggestedReplies: ["Could you tell me more?", "That sounds good to me."]
        )
    }

    // MARK: - Unified Transport with Automatic Gemini Free-Model Fallback & Transient Retry

    private func sendChat(systemPrompt: String, messages: [AIChatTurn]) async throws -> (text: String, usedModel: String) {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw AITutorError.missingAPIKey }

        switch provider {
        case .gemini:
            return try await sendGeminiWithFallback(apiKey: key, systemPrompt: systemPrompt, messages: messages)
        case .openrouter:
            let text = try await sendOpenAICompatible(
                endpoint: "https://openrouter.ai/api/v1/chat/completions",
                apiKey: key,
                model: modelName.isEmpty ? provider.defaultModel : modelName,
                systemPrompt: systemPrompt,
                messages: messages,
                extraHeaders: ["HTTP-Referer": "https://github.com/shuweichou-code/WidgetVocab", "X-Title": "WidgetVocab"]
            )
            return (text, modelName)
        case .groq:
            let text = try await sendOpenAICompatible(
                endpoint: "https://api.groq.com/openai/v1/chat/completions",
                apiKey: key,
                model: modelName.isEmpty ? provider.defaultModel : modelName,
                systemPrompt: systemPrompt,
                messages: messages
            )
            return (text, modelName)
        case .openai:
            let text = try await sendOpenAICompatible(
                endpoint: "https://api.openai.com/v1/chat/completions",
                apiKey: key,
                model: modelName.isEmpty ? provider.defaultModel : modelName,
                systemPrompt: systemPrompt,
                messages: messages
            )
            return (text, modelName)
        }
    }

    private func sendGeminiWithFallback(
        apiKey: String,
        systemPrompt: String,
        messages: [AIChatTurn],
        attachedWavData: Data? = nil,
        attachedPromptText: String? = nil
    ) async throws -> (text: String, usedModel: String) {
        let preferred = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        var candidates: [String] = []
        if !preferred.isEmpty { candidates.append(preferred) }
        for fallback in AIProvider.gemini.suggestedModels where !candidates.contains(fallback) {
            candidates.append(fallback)
        }

        var lastError: Error = AITutorError.emptyResponse
        var networkRetriesRemaining = 2

        for candidate in candidates {
            var attempt = 0
            while attempt < 2 {
                attempt += 1
                do {
                    let text = try await callGeminiOnce(
                        apiKey: apiKey,
                        model: candidate,
                        systemPrompt: systemPrompt,
                        messages: messages,
                        attachedWavData: attachedWavData,
                        attachedPromptText: attachedPromptText
                    )
                    if candidate != modelName {
                        modelName = candidate
                    }
                    return (text, candidate)
                } catch let err as AITutorError {
                    lastError = err
                    if err.isFatalAuthError {
                        throw err
                    }
                    switch err {
                    case .httpError(let code, _) where code == 429 || code == 500 || code == 502 || code == 503 || code == 504 || code == 408:
                        if attempt == 1 {
                            try? await Task.sleep(nanoseconds: 900_000_000)
                        }
                        break // Move to next fallback model on next outer iteration if second attempt fails
                    case .httpError(let code, _) where code == 404 || code == 400:
                        attempt = 2 // Immediately try next fallback model
                    case .emptyResponse:
                        if attempt == 1 {
                            try? await Task.sleep(nanoseconds: 600_000_000)
                        }
                    default:
                        throw err
                    }
                } catch let urlError as URLError where urlError.code != .cancelled {
                    // Cellular tower handoff / brief driving signal drop: retry transparently!
                    lastError = urlError
                    if networkRetriesRemaining > 0 {
                        networkRetriesRemaining -= 1
                        let waitNs: UInt64 = (networkRetriesRemaining == 1) ? 1_200_000_000 : 2_000_000_000
                        try? await Task.sleep(nanoseconds: waitNs)
                        continue
                    }
                    throw urlError
                } catch {
                    lastError = error
                    throw error
                }
            }
        }
        throw lastError
    }

    /// Normalizes conversation history for Gemini `generateContent`:
    /// 1. Drops empty turns (Gemini returns HTTP 400 on empty text parts).
    /// 2. Ensures `contents` ALWAYS starts with role `"user"` (prepends a brief starter turn if history starts with `"model"`).
    /// 3. Merges consecutive same-role turns so roles strictly alternate `user -> model -> user`.
    private func buildNormalizedGeminiContents(
        messages: [AIChatTurn],
        attachedWavData: Data?,
        attachedPromptText: String?
    ) -> [[String: Any]] {
        var contents: [[String: Any]] = []

        for turn in messages {
            let trimmed = turn.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let role = turn.isUser ? "user" : "model"

            if contents.isEmpty && role == "model" {
                contents.append([
                    "role": "user",
                    "parts": [["text": "Let's start the roleplay conversation."]]
                ])
            }

            if var last = contents.last, (last["role"] as? String) == role,
               var parts = last["parts"] as? [[String: Any]] {
                parts.append(["text": trimmed])
                last["parts"] = parts
                contents[contents.count - 1] = last
            } else {
                contents.append([
                    "role": role,
                    "parts": [["text": trimmed]]
                ])
            }
        }

        if let wavData = attachedWavData, !wavData.isEmpty {
            let userParts: [[String: Any]] = [
                ["text": attachedPromptText ?? "Listen to the attached audio and reply."],
                [
                    "inlineData": [
                        "mimeType": "audio/wav",
                        "data": wavData.base64EncodedString()
                    ]
                ]
            ]

            if var last = contents.last, (last["role"] as? String) == "user",
               var parts = last["parts"] as? [[String: Any]] {
                parts.append(contentsOf: userParts)
                last["parts"] = parts
                contents[contents.count - 1] = last
            } else {
                contents.append([
                    "role": "user",
                    "parts": userParts
                ])
            }
        }

        // Gemini 3.5+ rejects requests whose last non-empty turn is role "model"
        if let lastRole = contents.last?["role"] as? String, lastRole == "model" {
            contents.append([
                "role": "user",
                "parts": [["text": "Please continue."]]
            ])
        }

        return contents
    }

    private func callGeminiOnce(
        apiKey: String,
        model: String,
        systemPrompt: String,
        messages: [AIChatTurn],
        attachedWavData: Data? = nil,
        attachedPromptText: String? = nil
    ) async throws -> String {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
            throw AITutorError.invalidURL
        }

        let contents = buildNormalizedGeminiContents(
            messages: messages,
            attachedWavData: attachedWavData,
            attachedPromptText: attachedPromptText
        )
        guard !contents.isEmpty else { throw AITutorError.emptyResponse }

        // Clean Gemini 3+ REST payload (official camelCase keys, no deprecated sampling params)
        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": contents
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 28
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        let httpCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(httpCode) else {
            let msg = extractErrorMessage(from: data)
            throw AITutorError.httpError(code: httpCode, message: msg)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let cands = json["candidates"] as? [[String: Any]],
              let first = cands.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            throw AITutorError.emptyResponse
        }

        let text = parts.compactMap { $0["text"] as? String }.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw AITutorError.emptyResponse }
        return text
    }

    private func sendOpenAICompatible(
        endpoint: String,
        apiKey: String,
        model: String,
        systemPrompt: String,
        messages: [AIChatTurn],
        extraHeaders: [String: String] = [:]
    ) async throws -> String {
        guard let url = URL(string: endpoint) else { throw AITutorError.invalidURL }

        var payloadMessages: [[String: String]] = [
            ["role": "system", "content": systemPrompt]
        ]
        for turn in messages {
            let trimmed = turn.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            payloadMessages.append([
                "role": turn.isUser ? "user" : "assistant",
                "content": trimmed
            ])
        }

        let body: [String: Any] = [
            "model": model,
            "messages": payloadMessages
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 28
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        for (k, v) in extraHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        var lastError: Error = AITutorError.emptyResponse
        for attempt in 1...2 {
            do {
                let (data, response) = try await URLSession.shared.data(for: req)
                let httpCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard (200..<300).contains(httpCode) else {
                    let msg = extractErrorMessage(from: data)
                    let err = AITutorError.httpError(code: httpCode, message: msg)
                    if (httpCode == 429 || httpCode >= 500) && attempt == 1 {
                        lastError = err
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                        continue
                    }
                    throw err
                }

                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let choices = json["choices"] as? [[String: Any]],
                      let first = choices.first,
                      let msg = first["message"] as? [String: Any],
                      let content = msg["content"] as? String else {
                    throw AITutorError.emptyResponse
                }
                let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { throw AITutorError.emptyResponse }
                return trimmed
            } catch let urlError as URLError where urlError.code != .cancelled && attempt == 1 {
                lastError = urlError
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                continue
            } catch {
                throw error
            }
        }
        throw lastError
    }

    private func extractErrorMessage(from data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let errObj = json["error"] as? [String: Any],
           let message = errObj["message"] as? String {
            return message
        }
        return String(data: data, encoding: .utf8)?.prefix(180).description ?? "未知錯誤"
    }
}
