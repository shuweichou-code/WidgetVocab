import Foundation

// MARK: - Grammar Sentence Builder Data (Epop 文法排排看)

struct GrammarChallenge: Identifiable, Hashable {
    let id: String
    let category: String
    let cefr: String
    let promptZh: String
    let tokens: [String]          // Ordered correct tokens
    let distractors: [String]     // Extra decoy tiles to sharpen grammar intuition
    let grammarPoint: String
    let explanationZh: String

    var fullSentence: String {
        tokens.joined(separator: " ")
    }
}

// MARK: - Listening & Shadowing Data (Epop 聽力與跟讀訓練)

struct ListeningItem: Identifiable, Hashable {
    let id: String
    let topic: String
    let cefr: String
    let sentenceEn: String
    let translationZh: String
    let clozeWord: String
    let accentTipZh: String
}

// MARK: - Practical Roleplay Dialogue Data (Epop 實戰情境對話)

struct RoleplayReplyOption: Identifiable, Hashable {
    let id: String
    let textEn: String
    let meaningZh: String
    let highlightPhrase: String
    let coachTipZh: String
}

struct RoleplayTurn: Identifiable, Hashable {
    let id: String
    let partnerLineEn: String
    let partnerLineZh: String
    let missionZh: String
    let options: [RoleplayReplyOption]
    let keywords: [String]
}

struct RoleplayScenario: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let cefr: String
    let icon: String
    let accentHex: String
    let partnerName: String
    let partnerRole: String
    let turns: [RoleplayTurn]
}

// MARK: - Curated Epop Curriculum Repository

enum EpopCurriculum {
    static let grammarCategories: [String] = [
        "全部題型",
        "時態與完成式",
        "假設與條件句",
        "關係子句",
        "被動與使役",
        "動名詞與介系詞",
        "商務與旅遊萬用"
    ]

    static let grammarChallenges: [GrammarChallenge] = [
        // 1. 時態與完成式
        GrammarChallenge(
            id: "g01", category: "時態與完成式", cefr: "B1",
            promptZh: "我從去年開始就每天練習十分鐘英文。",
            tokens: ["I", "have", "been", "practicing", "English", "every", "day", "since", "last", "year."],
            distractors: ["practiced", "for"],
            grammarPoint: "現在完成進行式 + since（過去某個時間點）",
            explanationZh: "表示「從過去某時間點一直持續到現在且仍在進行」要用 have/has been + V-ing。last year 是明確時間點，所以配 since 而不是 for。"
        ),
        GrammarChallenge(
            id: "g02", category: "時態與完成式", cefr: "B1",
            promptZh: "我們到機場時，那班飛機已經起飛了。",
            tokens: ["By", "the", "time", "we", "arrived,", "the", "plane", "had", "already", "taken", "off."],
            distractors: ["has", "took"],
            grammarPoint: "過去完成式 had + p.p.（比過去更早發生）",
            explanationZh: "arrived 是過去式，「飛機起飛」比「抵達機場」更早發生，因此必須用過去完成式 had already taken off。"
        ),
        GrammarChallenge(
            id: "g03", category: "時態與完成式", cefr: "A2",
            promptZh: "你曾經去過京都賞楓嗎？",
            tokens: ["Have", "you", "ever", "been", "to", "Kyoto", "in", "autumn?"],
            distractors: ["gone", "Did"],
            grammarPoint: "Have you ever been to...（曾經去過）",
            explanationZh: "問「曾經去過（且已回來）」要用 have been to；若用 have gone to 則代表人現在還在那裡沒回來。"
        ),
        GrammarChallenge(
            id: "g04", category: "時態與完成式", cefr: "B2",
            promptZh: "到下週五之前，我們將會完成這份報告。",
            tokens: ["By", "next", "Friday,", "we", "will", "have", "finished", "this", "report."],
            distractors: ["finishing", "had"],
            grammarPoint: "未來完成式 will have + p.p.",
            explanationZh: "遇到 By + 未來時間點（By next Friday），表示「到了那個未來時間點之前已經完成」，標準句型是 will have + 過去分詞。"
        ),
        GrammarChallenge(
            id: "g05", category: "時態與完成式", cefr: "A2",
            promptZh: "昨天晚上八點你在做什麼？",
            tokens: ["What", "were", "you", "doing", "at", "eight", "last", "night?"],
            distractors: ["did", "do"],
            grammarPoint: "過去進行式 were/was + V-ing",
            explanationZh: "強調過去某個「精確時間點」（at eight last night）正在進行的動作，要用過去進行式 were you doing。"
        ),

        // 2. 假設與條件句
        GrammarChallenge(
            id: "g06", category: "假設與條件句", cefr: "B1",
            promptZh: "如果明天下雨，我們就改去美術館。",
            tokens: ["If", "it", "rains", "tomorrow,", "we", "will", "visit", "the", "museum", "instead."],
            distractors: ["will rain", "would"],
            grammarPoint: "條件句：If 子句用現在式代替未來式",
            explanationZh: "描述真實可能發生的未來條件時，If 引導的條件子句不可用 will，必須用現在簡單式 rains，主要子句才用 will visit。"
        ),
        GrammarChallenge(
            id: "g07", category: "假設與條件句", cefr: "B2",
            promptZh: "如果我是你，我會立刻接受那個工作機會。",
            tokens: ["If", "I", "were", "you,", "I", "would", "accept", "that", "offer", "right", "away."],
            distractors: ["am", "will"],
            grammarPoint: "與現在事實相反的假設語氣（If S + were, S + would V）",
            explanationZh: "假設與現在事實相反的情境（我不是你）時，be 動詞正式與考試一律用 were，主句搭配 would + 原形動詞。"
        ),
        GrammarChallenge(
            id: "g08", category: "假設與條件句", cefr: "C1",
            promptZh: "如果我當時早點出門，就不會錯過高鐵了。",
            tokens: ["If", "I", "had", "left", "earlier,", "I", "wouldn't", "have", "missed", "the", "train."],
            distractors: ["left", "wouldn't miss"],
            grammarPoint: "與過去事實相反（If S + had p.p., S + would have p.p.）",
            explanationZh: "後悔過去已發生的事，條件子句用過去完成式 had left，主句用 would(n't) have + 過去分詞 missed。"
        ),
        GrammarChallenge(
            id: "g09", category: "假設與條件句", cefr: "B1",
            promptZh: "除非你事先訂位，否則週末很難有位子。",
            tokens: ["Unless", "you", "book", "in", "advance,", "it's", "hard", "to", "get", "a", "table."],
            distractors: ["don't", "if"],
            grammarPoint: "Unless = If...not（本身已含否定）",
            explanationZh: "Unless 就等於「除非／如果不」，本身已經帶否定語意，後面子句直接接肯定動詞 book，不可再加 don't。"
        ),
        GrammarChallenge(
            id: "g10", category: "假設與條件句", cefr: "B2",
            promptZh: "我真希望我現在能講一口流利的日文。",
            tokens: ["I", "wish", "I", "could", "speak", "Japanese", "fluently", "now."],
            distractors: ["can", "spoke"],
            grammarPoint: "I wish + 過去式 / could + V（對現在的願望）",
            explanationZh: "表達與現在事實相反的願望，wish 後面的動詞要往過去退一格，所以用 could speak 而非 can speak。"
        ),

        // 3. 關係子句
        GrammarChallenge(
            id: "g11", category: "關係子句", cefr: "B1",
            promptZh: "我昨天買的那本書非常實用。",
            tokens: ["The", "book", "that", "I", "bought", "yesterday", "is", "very", "useful."],
            distractors: ["what", "who"],
            grammarPoint: "受格關係代名詞 that / which 修飾先行詞",
            explanationZh: "先行詞是 The book（事物），要用 that 或 which 連接形容詞子句；what 不能前面再放先行詞。"
        ),
        GrammarChallenge(
            id: "g12", category: "關係子句", cefr: "B2",
            promptZh: "這正是我一直想找的解決方案。",
            tokens: ["This", "is", "exactly", "what", "I", "have", "been", "looking", "for."],
            distractors: ["that", "which"],
            grammarPoint: "複合關係代名詞 what = the thing that",
            explanationZh: "exactly 後面沒有先行名詞，所以要用自帶先行詞概念的 what（＝我一直在找的東西），不能單獨用 that。"
        ),
        GrammarChallenge(
            id: "g13", category: "關係子句", cefr: "B2",
            promptZh: "我們去了一間老闆非常親切的咖啡廳。",
            tokens: ["We", "visited", "a", "café", "whose", "owner", "was", "super", "friendly."],
            distractors: ["which", "who"],
            grammarPoint: "所有格關係代名詞 whose + 名詞",
            explanationZh: "表示「這間咖啡廳的老闆（its owner）」所有關係時，無論人或物都使用所有格關代 whose + 名詞。"
        ),
        GrammarChallenge(
            id: "g14", category: "關係子句", cefr: "B1",
            promptZh: "台北是一座你可以半夜吃到美食的城市。",
            tokens: ["Taipei", "is", "a", "city", "where", "you", "can", "find", "great", "food", "at", "midnight."],
            distractors: ["which", "when"],
            grammarPoint: "關係副詞 where（= in which）修飾地點",
            explanationZh: "後面子句 you can find great food 結構已完整（主詞、動詞、受詞都有），缺少地點副詞，因此用 where。"
        ),
        GrammarChallenge(
            id: "g15", category: "關係子句", cefr: "B2",
            promptZh: "她通過了雅思考試，這讓全家都很開心。",
            tokens: ["She", "passed", "the", "IELTS", "exam,", "which", "made", "her", "family", "proud."],
            distractors: ["that", "what"],
            grammarPoint: "逗號後的非限定關係代名詞 , which（指代前整件事）",
            explanationZh: "逗號後面不可用 that！用 `, which` 可用來指代前面整件事「她考過雅思這件事」。"
        ),

        // 4. 被動與使役
        GrammarChallenge(
            id: "g16", category: "被動與使役", cefr: "B1",
            promptZh: "這封電子郵件必須在五點前寄出。",
            tokens: ["This", "email", "must", "be", "sent", "before", "five", "o'clock."],
            distractors: ["send", "sending"],
            grammarPoint: "情態助動詞被動語態：must be + p.p.",
            explanationZh: "主詞 This email 是「被寄出」，情態助動詞 must 後面接原形 be + 過去分詞 sent。"
        ),
        GrammarChallenge(
            id: "g17", category: "被動與使役", cefr: "B2",
            promptZh: "我明天要去剪頭髮。",
            tokens: ["I'm", "going", "to", "have", "my", "hair", "cut", "tomorrow."],
            distractors: ["cutting", "to cut"],
            grammarPoint: "使役動詞 have + 受詞 + p.p.（請人幫忙處理）",
            explanationZh: "「頭髮是被剪」且不是自己剪，英語慣用 have + 物 + 過去分詞（cut 的三態同形 cut-cut-cut）。"
        ),
        GrammarChallenge(
            id: "g18", category: "被動與使役", cefr: "B1",
            promptZh: "這支影片讓我對學英文更有自信。",
            tokens: ["This", "video", "made", "me", "feel", "more", "confident", "about", "English."],
            distractors: ["to feel", "feeling"],
            grammarPoint: "使役動詞 make + 受詞 + 原形動詞 V",
            explanationZh: "主動語態中，make / let / have 等使役動詞後面受詞補語直接接「原形動詞」feel，不可加 to！"
        ),
        GrammarChallenge(
            id: "g19", category: "被動與使役", cefr: "B2",
            promptZh: "這座美術館據說建於一百年前。",
            tokens: ["This", "museum", "is", "said", "to", "have", "been", "built", "a", "century", "ago."],
            distractors: ["building", "was"],
            grammarPoint: "be said to have been + p.p.（據說過去曾被…）",
            explanationZh: "「據說」是現在（is said），但「建造」發生在更早的過去且是被動，所以用完成被動不定詞 to have been built。"
        ),
        GrammarChallenge(
            id: "g20", category: "被動與使役", cefr: "B1",
            promptZh: "我原本被告知會議延期了。",
            tokens: ["I", "was", "told", "that", "the", "meeting", "had", "been", "postponed."],
            distractors: ["telling", "postpone"],
            grammarPoint: "過去被動 was told + 過去完成被動 had been postponed",
            explanationZh: "「被告知」用 was told，「延期」發生在被告知之前且是被動，所以用 had been postponed。"
        ),

        // 5. 動名詞與介系詞
        GrammarChallenge(
            id: "g21", category: "動名詞與介系詞", cefr: "B1",
            promptZh: "我很期待下週與你的團隊見面。",
            tokens: ["I", "look", "forward", "to", "meeting", "your", "team", "next", "week."],
            distractors: ["meet", "met"],
            grammarPoint: "look forward to + V-ing（to 是介系詞！）",
            explanationZh: "台灣學習者最常錯的多益必考題！look forward to 的 to 是「介系詞」，後面必須接名詞或動名詞 meeting。"
        ),
        GrammarChallenge(
            id: "g22", category: "動名詞與介系詞", cefr: "B1",
            promptZh: "你介意把冷氣稍微調高一點嗎？",
            tokens: ["Would", "you", "mind", "turning", "the", "AC", "up", "a", "bit?"],
            distractors: ["to turn", "turn"],
            grammarPoint: "Would you mind + V-ing（禮貌請求）",
            explanationZh: "mind 後面固定接動名詞 V-ing，絕不可接 to V；且若答應對方要說「Not at all! / Of course not!」（不介意）。"
        ),
        GrammarChallenge(
            id: "g23", category: "動名詞與介系詞", cefr: "B2",
            promptZh: "我已經習慣每天搭捷運通勤了。",
            tokens: ["I", "am", "used", "to", "commuting", "by", "MRT", "every", "day."],
            distractors: ["commute", "use"],
            grammarPoint: "be used to + V-ing（習慣於）vs. used to + V（過去常常）",
            explanationZh: "前面有 be 動詞的 `be used to` 表示「習慣於」，to 是介系詞所以接 V-ing；沒有 be 動詞的 `used to V` 才是指「過去常常」。"
        ),
        GrammarChallenge(
            id: "g24", category: "動名詞與介系詞", cefr: "B1",
            promptZh: "謝謝你百忙之中抽空回覆我。",
            tokens: ["Thank", "you", "for", "taking", "the", "time", "to", "reply."],
            distractors: ["take", "of"],
            grammarPoint: "Thank you for + V-ing",
            explanationZh: "介系詞 for 後面遇到動詞一定要加 -ing 變成動名詞 taking，這是英文書信最實用的致謝句型。"
        ),
        GrammarChallenge(
            id: "g25", category: "動名詞與介系詞", cefr: "B2",
            promptZh: "儘管下大雨，音樂會還是照常舉行。",
            tokens: ["Despite", "the", "heavy", "rain,", "the", "concert", "went", "on", "as", "planned."],
            distractors: ["Although", "of"],
            grammarPoint: "Despite + 名詞片語（不加 of！）vs. Although + 完整子句",
            explanationZh: "Despite 是介系詞，後面直接接名詞 the heavy rain（千萬不要寫成 Despite of！）；In spite of 才需要加 of。"
        ),

        // 6. 商務與旅遊萬用
        GrammarChallenge(
            id: "g26", category: "商務與旅遊萬用", cefr: "A2",
            promptZh: "請問我可以點一杯去冰微糖的拿鐵嗎？",
            tokens: ["Could", "I", "get", "an", "iced", "latte", "with", "less", "ice", "and", "less", "sugar?"],
            distractors: ["fewer", "many"],
            grammarPoint: "Could I get...（道地點餐）+ less + 不可數名詞",
            explanationZh: "ice 和 sugar 都是不可數名詞，表示「少一點」要用 less 而非 fewer；Could I get... 比 I want... 更自然有禮貌。"
        ),
        GrammarChallenge(
            id: "g27", category: "商務與旅遊萬用", cefr: "B1",
            promptZh: "請問方便讓我提前辦理入住嗎？",
            tokens: ["Would", "it", "be", "possible", "to", "check", "in", "a", "little", "early?"],
            distractors: ["checking", "can"],
            grammarPoint: "Would it be possible to + V（極高情商禮貌詢問）",
            explanationZh: "在飯店、機場或職場提出額外請求時，`Would it be possible to...` 語氣委婉又專業，成功率超高。"
        ),
        GrammarChallenge(
            id: "g28", category: "商務與旅遊萬用", cefr: "B2",
            promptZh: "請問我可以確認一下你剛剛說的截止日期嗎？",
            tokens: ["Could", "I", "double-check", "the", "deadline", "you", "just", "mentioned?"],
            distractors: ["mentioning", "what"],
            grammarPoint: "名詞 + (that) S + V 省略關代，精簡道地",
            explanationZh: "the deadline (that) you just mentioned 省略受格關代 that，是外商開會最常使用的確認句型。"
        ),
        GrammarChallenge(
            id: "g29", category: "商務與旅遊萬用", cefr: "B1",
            promptZh: "請問這個尺寸有其他顏色可以試穿嗎？",
            tokens: ["Do", "you", "have", "this", "in", "another", "color", "I", "could", "try", "on?"],
            distractors: ["other", "wearing"],
            grammarPoint: "another + 單數名詞；try on（試穿）",
            explanationZh: "color 是單數可數名詞，前面配 another；「試穿」要用片語 try on 而不是 wear。"
        ),
        GrammarChallenge(
            id: "g30", category: "商務與旅遊萬用", cefr: "B2",
            promptZh: "如果沒有其他問題，我們今天的會議就先到這邊。",
            tokens: ["If", "there", "are", "no", "further", "questions,", "let's", "wrap", "up", "for", "today."],
            distractors: ["is", "farther"],
            grammarPoint: "further（進一步的抽象概念）vs. farther（實際距離）",
            explanationZh: "questions 是複數配 are；抽象的「進一步問題／資訊」要用 further questions，wrap up 是會議收尾必備片語。"
        ),
    ]

    // MARK: - Listening & Shadowing Curriculum (24 Natural Spoken Sentences)

    static let listeningItems: [ListeningItem] = [
        ListeningItem(id: "l01", topic: "咖啡廳", cefr: "A2", sentenceEn: "Could I get a medium oat milk latte to go, please?", translationZh: "請問我可以點一杯中杯燕麥奶拿鐵外帶嗎？", clozeWord: "medium", accentTipZh: "Could I 常連音念成 /kʊdaɪ/，to go 表示外帶（英式常說 takeaway）。"),
        ListeningItem(id: "l02", topic: "日常問候", cefr: "A2", sentenceEn: "Long time no see! How have you been lately?", translationZh: "好久不見！你最近過得怎麼樣？", clozeWord: "lately", accentTipZh: "How have you 在母語語速中常弱讀成 /haʊvjə/。"),
        ListeningItem(id: "l03", topic: "機場旅遊", cefr: "B1", sentenceEn: "Would you prefer a window seat or an aisle seat?", translationZh: "請問您想要靠窗座位還是靠走道座位？", clozeWord: "aisle", accentTipZh: "aisle 的 s 不發音，念作 /aɪl/，跟 I'll 同音！"),
        ListeningItem(id: "l04", topic: "機場旅遊", cefr: "B1", sentenceEn: "Your boarding gate has been changed to Gate twenty-four.", translationZh: "您的登機門已更改為 24 號登機門。", clozeWord: "changed", accentTipZh: "has been 在快語速裡常弱讀成 /əzbɪn/，重音落在 gate 與 twenty-four。"),
        ListeningItem(id: "l05", topic: "餐廳點餐", cefr: "B1", sentenceEn: "Everything looks delicious—what do you recommend here?", translationZh: "每道菜看起來都好好吃，你推薦這裡點什麼？", clozeWord: "recommend", accentTipZh: "what do you 口語常連讀成 /wʌdəjə/，recommend 重音在最後音節 -mend。"),
        ListeningItem(id: "l06", topic: "飯店住宿", cefr: "B1", sentenceEn: "Is breakfast included, or do we need to pay separately?", translationZh: "早餐有包含在房費裡嗎，還是要另外付費？", clozeWord: "included", accentTipZh: "注意 separately 念 3 音節 /ˈseprətli/，中間的 a 幾乎弱化不發音。"),
        ListeningItem(id: "l07", topic: "職場開會", cefr: "B2", sentenceEn: "Let's touch base tomorrow morning to make sure we're on the same page.", translationZh: "我們明天早上簡短對焦一下，確保大家想法一致。", clozeWord: "same", accentTipZh: "make sure 連讀時 k 會微弱化，重音落在 touch base 與 same page。"),
        ListeningItem(id: "l08", topic: "職場開會", cefr: "B2", sentenceEn: "Could we push the deadline back by two days if possible?", translationZh: "如果可以的話，我們能把截止日期往後延兩天嗎？", clozeWord: "deadline", accentTipZh: "push ... back 是職場常說的「延後」，if possible 結尾語調微揚顯得客氣。"),
        ListeningItem(id: "l09", topic: "面試表達", cefr: "B2", sentenceEn: "I thrive in collaborative environments where ideas are openly shared.", translationZh: "我在大家樂於分享想法的合作環境中表現得最好。", clozeWord: "collaborative", accentTipZh: "collaborative 重音在第二音節 /kəˈlæbərətɪv/。"),
        ListeningItem(id: "l10", topic: "生活聊天", cefr: "B1", sentenceEn: "I completely lost track of time while reading that novel.", translationZh: "我看那本小說看到完全忘記時間了。", clozeWord: "track", accentTipZh: "lost track 兩個 t 合併只發一次音（同音省略），聽起來像 /lɒstræk/。"),
        ListeningItem(id: "l11", topic: "旅遊購物", cefr: "A2", sentenceEn: "Could I try this jacket on in a larger size?", translationZh: "請問這件外套我可以試穿大一號的尺寸嗎？", clozeWord: "larger", accentTipZh: "jacket on 連音念作 /ˈdʒækɪtɒn/，美式 t 會彈舌化。"),
        ListeningItem(id: "l12", topic: "生活建議", cefr: "B1", sentenceEn: "Reviewing five words during your commute really adds up over time.", translationZh: "通勤時複習五個單字，日積月累下來效果真的很可觀。", clozeWord: "commute", accentTipZh: "adds up 連音成 /ædzʌp/，意思為「日積月累、積少成多」。"),
        ListeningItem(id: "l13", topic: "天氣日常", cefr: "A2", sentenceEn: "It looks like it's going to rain—better grab an umbrella.", translationZh: "看起來快要下雨了，最好帶把傘出門。", clozeWord: "umbrella", accentTipZh: "going to 口語常縮讀成 gonna，grab an 連音為 /ɡræbən/。"),
        ListeningItem(id: "l14", topic: "職場書信", cefr: "B2", sentenceEn: "Thank you for getting back to me so quickly on this matter.", translationZh: "謝謝你針對這件事這麼快回覆我。", clozeWord: "quickly", accentTipZh: "get back to someone 是母語者最常說的「回覆某人」。"),
        ListeningItem(id: "l15", topic: "道地片語", cefr: "B2", sentenceEn: "At first I was nervous, but the presentation turned out great.", translationZh: "一開始我很緊張，但簡報結果出乎意料地順利。", clozeWord: "turned", accentTipZh: "turned out 連音為 /tɜːrndaʊt/，d 直接接到 out 上。"),
        ListeningItem(id: "l16", topic: "電話溝通", cefr: "B1", sentenceEn: "Sorry, you're breaking up a little—could you repeat that?", translationZh: "不好意思，你那邊收訊有點斷斷續續，可以再說一次嗎？", clozeWord: "breaking", accentTipZh: "breaking up 在講電話時專指「訊號斷訊、聽不清楚」。"),
    ]

    // MARK: - Practical Roleplay Scenarios (Epop 實戰情境對話)

    static let roleplayScenarios: [RoleplayScenario] = [
        RoleplayScenario(
            id: "rp_cafe",
            title: "咖啡廳點餐",
            subtitle: "點客製化飲品、調整冰塊甜度與內用外帶",
            cefr: "A2–B1",
            icon: "cup.and.saucer.fill",
            accentHex: "#B45309",
            partnerName: "Emma",
            partnerRole: "咖啡師 Barista",
            turns: [
                RoleplayTurn(
                    id: "cafe_1",
                    partnerLineEn: "Good morning! Welcome to Amber Roasters. What can I get started for you today?",
                    partnerLineZh: "早安！歡迎來到 Amber 咖啡。今天想點些什麼呢？",
                    missionZh: "禮貌點一杯冰拿鐵，或請對方推薦招牌飲品。",
                    options: [
                        RoleplayReplyOption(id: "c1a", textEn: "Hi! Could I get a medium iced latte, please?", meaningZh: "嗨！請問可以給我一杯中杯冰拿鐵嗎？", highlightPhrase: "Could I get...", coachTipZh: "母語者最自然的點餐開頭，親切又有禮貌！"),
                        RoleplayReplyOption(id: "c1b", textEn: "Morning! What's your most popular drink here?", meaningZh: "早安！請問這裡最受歡迎的飲品是什麼？", highlightPhrase: "most popular drink", coachTipZh: "第一次去新咖啡廳超好用的破冰問句。"),
                        RoleplayReplyOption(id: "c1c", textEn: "I'd like an iced americano with a splash of oat milk.", meaningZh: "我想要一杯冰美式，加一點燕麥奶。", highlightPhrase: "a splash of", coachTipZh: "a splash of 表示「淋上一點點（牛奶／糖漿）」，超道地！")
                    ],
                    keywords: ["latte", "coffee", "americano", "drink", "recommend", "popular", "get", "like"]
                ),
                RoleplayTurn(
                    id: "cafe_2",
                    partnerLineEn: "Great choice! Would you like to customize the ice or sweetness level?",
                    partnerLineZh: "好選擇！請問冰塊或甜度需要調整嗎？",
                    missionZh: "告訴店員你想微冰、無糖或微糖。",
                    options: [
                        RoleplayReplyOption(id: "c2a", textEn: "Less ice and no sugar, please.", meaningZh: "請幫我微冰無糖，謝謝。", highlightPhrase: "Less ice / no sugar", coachTipZh: "記住冰跟糖不可數，用 less 不用 fewer！"),
                        RoleplayReplyOption(id: "c2b", textEn: "Half sugar and light ice would be perfect.", meaningZh: "半糖少冰就很完美了。", highlightPhrase: "light ice", coachTipZh: "在歐美點飲料時，light ice 比 less ice 更常聽到喔！"),
                        RoleplayReplyOption(id: "c2c", textEn: "Regular is totally fine for me, thanks.", meaningZh: "正常冰糖就可以了，謝謝。", highlightPhrase: "Regular is fine", coachTipZh: "簡短俐落的標準回答。")
                    ],
                    keywords: ["ice", "sugar", "less", "light", "no", "half", "regular", "fine"]
                ),
                RoleplayTurn(
                    id: "cafe_3",
                    partnerLineEn: "Got it! Will that be for here or to go? Also, can I grab a name for the cup?",
                    partnerLineZh: "收到！請問內用還是外帶？另外杯子上要寫什麼名字呢？",
                    missionZh: "回答內用或外帶，並告知你的名字。",
                    options: [
                        RoleplayReplyOption(id: "c3a", textEn: "To go, please. My name is Vic.", meaningZh: "外帶，謝謝。我叫 Vic。", highlightPhrase: "To go, please", coachTipZh: "美式外帶說 to go，內用說 for here。"),
                        RoleplayReplyOption(id: "c3b", textEn: "For here, please—I'll be working on my laptop for a bit.", meaningZh: "內用，謝謝，我會用一下筆電。", highlightPhrase: "For here", coachTipZh: "順便延伸聊一句，讓對話更自然！"),
                        RoleplayReplyOption(id: "c3c", textEn: "To go, and could I also add a croissant?", meaningZh: "外帶，另外可以再加點一個可頌嗎？", highlightPhrase: "add a croissant", coachTipZh: "結帳前加點餐點的萬用說法。")
                    ],
                    keywords: ["go", "here", "name", "takeaway", "please", "add"]
                ),
                RoleplayTurn(
                    id: "cafe_4",
                    partnerLineEn: "Awesome, your total comes to five fifty. You can tap your card whenever you're ready!",
                    partnerLineZh: "太好了，總共是 5.5 美元，準備好隨時可以感應刷卡！",
                    missionZh: "表示要用 Apple Pay 感應支付並詢問是否需要收據。",
                    options: [
                        RoleplayReplyOption(id: "c4a", textEn: "I'll pay with Apple Pay. No receipt needed, thank you!", meaningZh: "我用 Apple Pay 付款，不用收據，謝謝！", highlightPhrase: "No receipt needed", coachTipZh: "結帳秒速過關的超自然句型！"),
                        RoleplayReplyOption(id: "c4b", textEn: "Sure, tapping now. Could I have a receipt, please?", meaningZh: "好，現在感應。可以給我收據嗎？", highlightPhrase: "Could I have a receipt", coachTipZh: "出差報帳必備句型。")
                    ],
                    keywords: ["pay", "card", "apple", "receipt", "thank", "thanks", "sure"]
                ),
            ]
        ),
        RoleplayScenario(
            id: "rp_airport",
            title: "機場報到與通關",
            subtitle: "劃位選靠窗、托運行李與回答海關問題",
            cefr: "B1",
            icon: "airplane.departure",
            accentHex: "#2563EB",
            partnerName: "Daniel",
            partnerRole: "地勤與海關人員",
            turns: [
                RoleplayTurn(
                    id: "air_1",
                    partnerLineEn: "Good afternoon! May I see your passport and booking confirmation, please?",
                    partnerLineZh: "午安！請問可以看一下您的護照和訂位確認單嗎？",
                    missionZh: "遞上護照並主動詢問能否安排靠窗座位。",
                    options: [
                        RoleplayReplyOption(id: "a1a", textEn: "Here you go. Would it be possible to get a window seat?", meaningZh: "給你。請問有可能幫我安排靠窗座位嗎？", highlightPhrase: "Would it be possible to...", coachTipZh: "非常加分的禮貌問法，地勤通常會盡力幫忙！"),
                        RoleplayReplyOption(id: "a1b", textEn: "Sure, here's my passport. I prefer an aisle seat if available.", meaningZh: "當然，這是我的護照。如果有空位我偏好靠走道。", highlightPhrase: "aisle seat if available", coachTipZh: "記住 aisle 念作 /aɪl/！")
                    ],
                    keywords: ["passport", "here", "window", "aisle", "seat", "possible"]
                ),
                RoleplayTurn(
                    id: "air_2",
                    partnerLineEn: "Let me check—yes, 18A is available! Are you checking any bags today?",
                    partnerLineZh: "我查一下——有，18A 有空位！您今天有需要托運行李嗎？",
                    missionZh: "說明你有一件托運行李和一件隨身登機包。",
                    options: [
                        RoleplayReplyOption(id: "a2a", textEn: "Yes, just this one suitcase to check in, and one carry-on backpack.", meaningZh: "是的，就這一件行李箱要托運，還有一個隨身後背包。", highlightPhrase: "carry-on", coachTipZh: "托運說 check in，手提登機行李說 carry-on！"),
                        RoleplayReplyOption(id: "a2b", textEn: "No checked bags today—I'm traveling light with just a carry-on.", meaningZh: "今天沒有托運行李，我輕裝出行只有手提行李。", highlightPhrase: "traveling light", coachTipZh: "traveling light 是「輕裝旅行」的超道地說法。")
                    ],
                    keywords: ["suitcase", "bag", "bags", "check", "carry", "one", "no", "yes"]
                ),
                RoleplayTurn(
                    id: "air_3",
                    partnerLineEn: "(At Immigration) Welcome! What is the purpose of your visit, and how long will you be staying?",
                    partnerLineZh: "（海關櫃檯）歡迎！請問您此行目的是什麼，預計停留幾天？",
                    missionZh: "清楚回答來觀光旅遊（或出差）與停留天數。",
                    options: [
                        RoleplayReplyOption(id: "a3a", textEn: "I'm here for sightseeing, and I'll be staying for seven days.", meaningZh: "我是來觀光旅遊的，預計停留七天。", highlightPhrase: "for sightseeing", coachTipZh: "海關最常問的必考題，直接簡潔回答目的與天數即可！"),
                        RoleplayReplyOption(id: "a3b", textEn: "I'm attending a tech conference for four days, then traveling for three.", meaningZh: "我來參加四天的科技研討會，之後再旅遊三天。", highlightPhrase: "attending a conference", coachTipZh: "商務兼旅遊的清楚答法。")
                    ],
                    keywords: ["sightseeing", "vacation", "travel", "business", "conference", "days", "week", "staying"]
                ),
                RoleplayTurn(
                    id: "air_4",
                    partnerLineEn: "Where will you be staying during your trip? Have a wonderful time!",
                    partnerLineZh: "旅途期間您會住在哪裡呢？祝您旅途愉快！",
                    missionZh: "說明入住市區飯店並致謝。",
                    options: [
                        RoleplayReplyOption(id: "a4a", textEn: "I'm staying at a hotel downtown near the main station. Thank you!", meaningZh: "我住在市中心主車站附近的飯店，謝謝你！", highlightPhrase: "hotel downtown", coachTipZh: "簡短明確，順利通關！"),
                        RoleplayReplyOption(id: "a4b", textEn: "I booked an Airbnb near Shibuya. Thanks so much!", meaningZh: "我在澀谷附近訂了一間民宿，非常感謝！", highlightPhrase: "booked an Airbnb", coachTipZh: "自由行最常用的自然回答。")
                    ],
                    keywords: ["hotel", "staying", "airbnb", "downtown", "station", "thank", "thanks"]
                ),
            ]
        ),
        RoleplayScenario(
            id: "rp_hotel",
            title: "飯店入住與需求",
            subtitle: "提早入住、詢問早餐與免費 Wi-Fi",
            cefr: "A2–B1",
            icon: "bed.double.fill",
            accentHex: "#0F766E",
            partnerName: "Claire",
            partnerRole: "飯店櫃檯人員",
            turns: [
                RoleplayTurn(
                    id: "hot_1",
                    partnerLineEn: "Welcome to Grand Harbor Hotel! How may I assist you today?",
                    partnerLineZh: "歡迎光臨海港大飯店！請問今天有什麼需要協助的？",
                    missionZh: "表示有訂房要辦理入住。",
                    options: [
                        RoleplayReplyOption(id: "h1a", textEn: "Hi, I have a reservation under Vic Chou and I'd like to check in.", meaningZh: "你好，我用 Vic Chou 的名字訂了房，想要辦理入住。", highlightPhrase: "a reservation under...", coachTipZh: "報訂房姓名必備：a reservation under [姓名]！"),
                        RoleplayReplyOption(id: "h1b", textEn: "Hello! I know I'm a bit early, but could I store my luggage here?", meaningZh: "你好！我知道我早到了，請問可以先寄放行李嗎？", highlightPhrase: "store my luggage", coachTipZh: "還沒到入住時間先寄放行李的超實用句。")
                    ],
                    keywords: ["reservation", "check", "in", "luggage", "booking", "early"]
                ),
                RoleplayTurn(
                    id: "hot_2",
                    partnerLineEn: "Found your booking—three nights in a deluxe room! Your room is actually ready early.",
                    partnerLineZh: "找到您的訂房了，豪華房三晚！您的房間其實已經提早準備好了。",
                    missionZh: "表達感謝並詢問早餐時間與 Wi-Fi 密碼。",
                    options: [
                        RoleplayReplyOption(id: "h2a", textEn: "That's awesome, thank you! What time is breakfast served?", meaningZh: "太棒了，謝謝！請問早餐供應時間是幾點？", highlightPhrase: "What time is ... served", coachTipZh: "詢問供餐時間的標準說法。"),
                        RoleplayReplyOption(id: "h2b", textEn: "Wonderful! Could you also let me know the Wi-Fi password?", meaningZh: "太好了！請問也可以告訴我 Wi-Fi 密碼嗎？", highlightPhrase: "Wi-Fi password", coachTipZh: "入住必問第二名！")
                    ],
                    keywords: ["breakfast", "wifi", "wi-fi", "password", "time", "thank", "awesome"]
                ),
                RoleplayTurn(
                    id: "hot_3",
                    partnerLineEn: "Breakfast is from 6:30 to 10:00 on the second floor, and the Wi-Fi info is inside your key card holder. Need anything else?",
                    partnerLineZh: "早餐在二樓 6:30 到 10:00，Wi-Fi 資訊寫在房卡套裡。還需要其他協助嗎？",
                    missionZh: "詢問能否多要一顆枕頭或延後退房。",
                    options: [
                        RoleplayReplyOption(id: "h3a", textEn: "Actually, could we get an extra pillow sent up to the room?", meaningZh: "對了，請問可以幫我們多送一顆枕頭到房間嗎？", highlightPhrase: "an extra pillow", coachTipZh: "任何備品都能套用：an extra towel / blanket / bottle of water！"),
                        RoleplayReplyOption(id: "h3b", textEn: "Would a late check-out on Sunday be possible?", meaningZh: "請問星期天有可能延後退房嗎？", highlightPhrase: "late check-out", coachTipZh: "詢問延後退房必學關鍵詞 late check-out。")
                    ],
                    keywords: ["pillow", "extra", "late", "check-out", "checkout", "towel", "water", "no", "good"]
                ),
            ]
        ),
        RoleplayScenario(
            id: "rp_interview",
            title: "外商英文面試",
            subtitle: "自信自我介紹、談專案成就與反問面試官",
            cefr: "B2–C1",
            icon: "briefcase.fill",
            accentHex: "#7C3AED",
            partnerName: "Rachel",
            partnerRole: "面試官 Hiring Manager",
            turns: [
                RoleplayTurn(
                    id: "int_1",
                    partnerLineEn: "Thanks for joining us today! To kick things off, could you briefly walk me through your background?",
                    partnerLineZh: "謝謝你今天來面試！一開始可以先簡單介紹一下你的經歷嗎？",
                    missionZh: "用兩句話簡潔介紹你的專業背景與熱忱。",
                    options: [
                        RoleplayReplyOption(id: "i1a", textEn: "Thanks for having me! I specialize in building user-focused products and solving practical problems.", meaningZh: "謝謝邀請！我專長於打造以使用者為核心的產品並解決實際問題。", highlightPhrase: "specialize in", coachTipZh: "walk me through 是面試高頻詞，用 specialize in 開頭顯得專業俐落。"),
                        RoleplayReplyOption(id: "i1b", textEn: "Glad to be here! Over the past few years, I've led cross-functional projects from idea to launch.", meaningZh: "很高興來到這裡！過去幾年我帶領過跨部門專案從構想到上線。", highlightPhrase: "cross-functional", coachTipZh: "cross-functional（跨職能／跨部門）是外商履歷與面試黃金關鍵字。")
                    ],
                    keywords: ["thanks", "specialize", "experience", "product", "projects", "team", "background", "led"]
                ),
                RoleplayTurn(
                    id: "int_2",
                    partnerLineEn: "That sounds impressive. Can you tell me about a recent challenge and how you handled it?",
                    partnerLineZh: "聽起來很棒。可以分享一個你最近遇到的挑戰，以及你是怎麼處理的嗎？",
                    missionZh: "簡短說明遇到的困難與你的解決策略。",
                    options: [
                        RoleplayReplyOption(id: "i2a", textEn: "We faced a tight deadline, so I prioritized core features and aligned the team with daily check-ins.", meaningZh: "當時遇到緊迫的時程，我先排定核心功能優先順序，並用每日同步對齊團隊。", highlightPhrase: "prioritized core features", coachTipZh: "STAR 原則：簡短點出狀況＋行動，最有說服力！"),
                        RoleplayReplyOption(id: "i2b", textEn: "When user feedback showed confusion, I simplified the workflow and our retention improved significantly.", meaningZh: "當使用者回饋流程太複雜時，我簡化了動線，留存率因此顯著提升。", highlightPhrase: "improved significantly", coachTipZh: "帶出具體成果（impact）最能打動面試官。")
                    ],
                    keywords: ["deadline", "prioritized", "team", "feedback", "solution", "improved", "challenge", "problem"]
                ),
                RoleplayTurn(
                    id: "int_3",
                    partnerLineEn: "Great approach! Before we wrap up, do you have any questions for me about the team or role?",
                    partnerLineZh: "很棒的做法！在結束前，你對這個團隊或職位有什麼想問我的嗎？",
                    missionZh: "提出一個有深度的反問，展現積極度。",
                    options: [
                        RoleplayReplyOption(id: "i3a", textEn: "Yes! What would success look like in the first ninety days for this role?", meaningZh: "有的！請問這個職位在前九十天做到什麼程度會被視為成功？", highlightPhrase: "first ninety days", coachTipZh: "外商面試公認最強反問題之一，展現結果導向思維！"),
                        RoleplayReplyOption(id: "i3b", textEn: "How does the team collaborate across different time zones?", meaningZh: "請問團隊是如何跨時區協作溝通的？", highlightPhrase: "across different time zones", coachTipZh: "遠距或跨國公司面試超加分的務實提問。")
                    ],
                    keywords: ["success", "days", "team", "collaborate", "culture", "role", "questions", "goals"]
                ),
            ]
        ),
        RoleplayScenario(
            id: "rp_meeting",
            title: "跨國商務會議",
            subtitle: "更新專案進度、禮貌提出風險與收尾總結",
            cefr: "B2",
            icon: "person.3.fill",
            accentHex: "#0284C7",
            partnerName: "Marcus",
            partnerRole: "專案經理 PM",
            turns: [
                RoleplayTurn(
                    id: "mtg_1",
                    partnerLineEn: "Hey everyone, thanks for hopping on. Could you give us a quick update on your part of the launch?",
                    partnerLineZh: "嗨大家，謝謝上線開會。可以先快速更新一下你負責的上線進度嗎？",
                    missionZh: "回報進度順利並預告下一步。",
                    options: [
                        RoleplayReplyOption(id: "m1a", textEn: "Sure! We're right on track and wrapping up final testing this afternoon.", meaningZh: "沒問題！我們進度如期推進，今天下午就會完成最終測試。", highlightPhrase: "right on track", coachTipZh: "on track 是英文站會最常聽到的「進度如期」。"),
                        RoleplayReplyOption(id: "m1b", textEn: "Most tasks are done ahead of schedule, though I'd like to flag one minor risk.", meaningZh: "多數任務都提前完成了，不過我想先提醒一個小風險。", highlightPhrase: "flag one minor risk", coachTipZh: "flag（標記／提早示警）是外商開會超常用動詞！")
                    ],
                    keywords: ["track", "schedule", "testing", "progress", "done", "update", "risk"]
                ),
                RoleplayTurn(
                    id: "mtg_2",
                    partnerLineEn: "Appreciate the heads-up! Do you need any extra support from design or engineering to stay on schedule?",
                    partnerLineZh: "感謝提前通知！你需要設計或工程那邊提供額外支援以維持進度嗎？",
                    missionZh: "提出需要簡短確認某個細節，並主動承諾會後寄出摘要。",
                    options: [
                        RoleplayReplyOption(id: "m2a", textEn: "A quick ten-minute sync after this call would be super helpful. I'll follow up with an email.", meaningZh: "會後快速對焦十分鐘會非常有幫助，我等一下會寄信跟進。", highlightPhrase: "follow up with an email", coachTipZh: "主動說 follow up 展現極高可靠性。"),
                        RoleplayReplyOption(id: "m2b", textEn: "We're all set for now, and I'll keep everyone posted in the channel.", meaningZh: "目前都沒問題了，有更新我會隨時在群組同步大家。", highlightPhrase: "keep everyone posted", coachTipZh: "keep [someone] posted = 隨時讓大家知道最新消息！")
                    ],
                    keywords: ["sync", "follow", "email", "posted", "support", "help", "set", "good"]
                ),
            ]
        ),
        RoleplayScenario(
            id: "rp_shopping",
            title: "海外購物與退換貨",
            subtitle: "找尺寸、問退稅與禮貌換貨",
            cefr: "A2–B1",
            icon: "bag.fill",
            accentHex: "#DB2777",
            partnerName: "Hannah",
            partnerRole: "門市店員",
            turns: [
                RoleplayTurn(
                    id: "shp_1",
                    partnerLineEn: "Hi there! Let me know if you're looking for any specific size or style.",
                    partnerLineZh: "嗨！如果您在找特定尺寸或款式，隨時告訴我喔。",
                    missionZh: "詢問架上那件外套有沒有中號可以試穿。",
                    options: [
                        RoleplayReplyOption(id: "s1a", textEn: "Thanks! Do you have this jacket in a medium I could try on?", meaningZh: "謝謝！請問這件外套有中號可以讓我試穿嗎？", highlightPhrase: "in a medium", coachTipZh: "問尺寸直接說 in a small / medium / large！"),
                        RoleplayReplyOption(id: "s1b", textEn: "I'm just browsing for now, thanks—I'll let you know if I need help.", meaningZh: "我先隨便逛逛，謝謝，有需要再叫你。", highlightPhrase: "just browsing", coachTipZh: "國外逛街怕被打擾時最禮貌的萬用擋箭牌！")
                    ],
                    keywords: ["size", "medium", "small", "large", "try", "browsing", "looking"]
                ),
                RoleplayTurn(
                    id: "shp_2",
                    partnerLineEn: "Here's a medium—the fitting room is right over there! Also, we offer tax-free shopping for travelers.",
                    partnerLineZh: "這是中號，試衣間就在那邊！另外我們對旅客提供免稅退稅服務喔。",
                    missionZh: "說穿起來剛剛好，並確認退稅需要出示護照嗎。",
                    options: [
                        RoleplayReplyOption(id: "s2a", textEn: "It fits great! I'll take it. Do you need my passport for the tax refund?", meaningZh: "穿起來超合身！我要買這件。辦理退稅需要我的護照嗎？", highlightPhrase: "It fits great / tax refund", coachTipZh: "決定購買說 I'll take it，超自然！"),
                        RoleplayReplyOption(id: "s2b", textEn: "Love the color! Could I also check your exchange policy just in case?", meaningZh: "我很喜歡這個顏色！另外我可以先確認一下退換貨規定嗎？", highlightPhrase: "exchange policy", coachTipZh: "幫親友代購必問的一句。")
                    ],
                    keywords: ["fits", "take", "passport", "tax", "refund", "exchange", "buy"]
                ),
            ]
        ),
    ]
}
