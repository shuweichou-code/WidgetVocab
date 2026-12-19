#!/usr/bin/env python3
"""
Add curated real-life daily/travel/business phrases deck (`phrases`) and enrich
high-frequency words in `vocab.sqlite` with full bilingual example sentences
so Epop-style Context Fill-in-the-Blank and Listening Shadowing work 100% offline.
"""

import sqlite3
from pathlib import Path

DB_PATH = Path("/home/antigravity/WidgetVocab/Shared/Resources/vocab.sqlite")

# Extra real-life example sentences (word_lower -> (example_en, example_zh, synonyms))
EXTRA_EXAMPLES = {
    "schedule": ("Let's check our schedule before confirming the flight.", "在確認航班前，我們先檢查一下行程表吧。", "timetable, agenda, plan"),
    "recommend": ("Could you recommend a good local restaurant nearby?", "你能推薦附近一間好吃的在地餐廳嗎？", "suggest, advise, endorse"),
    "available": ("Is this table available for two people right now?", "這張兩人桌現在有空位嗎？", "free, accessible, open"),
    "confirm": ("Please confirm your reservation at least one day in advance.", "請至少提前一天確認您的訂位。", "verify, validate, affirm"),
    "cancel": ("We had to cancel the outdoor picnic because of the typhoon.", "因為颱風的關係，我們不得不取消戶外野餐。", "call off, revoke, abort"),
    "delay": ("Our flight experienced a two-hour delay due to heavy rain.", "我們的班機因為大雨延誤了兩個小時。", "postpone, hold up, defer"),
    "budget": ("We managed to finish the renovation well under budget.", "我們順利在預算之內完成了裝修。", "allowance, funds, allocation"),
    "deadline": ("Everyone worked together to meet Friday's tight deadline.", "大家齊心協力趕上星期五緊迫的截止日期。", "due date, cutoff, limit"),
    "feedback": ("Customer feedback helped us simplify the checkout process.", "顧客的回饋幫助我們簡化了結帳流程。", "response, input, review"),
    "priority": ("Safety is always our top priority during every flight.", "在每次飛行中，安全永遠是我們的首要考量。", "precedence, primary concern"),
    "negotiate": ("They spent three days negotiating the terms of the contract.", "他們花了三天協商合約條款。", "bargain, discuss, settle"),
    "approve": ("The manager will approve the travel expense report tomorrow.", "經理明天會核准這份差旅費報銷單。", "authorize, endorse, accept"),
    "deliver": ("The courier promised to deliver the package before noon.", "快遞承諾會在中午前把包裹送到。", "transport, hand over, ship"),
    "receipt": ("Could I have a receipt for my business expense claim?", "請問可以給我一張收據報帳用嗎？", "invoice, bill, proof"),
    "refund": ("You can request a full refund within fourteen days of purchase.", "購買後十四天內可以申請全額退款。", "reimbursement, return"),
    "exchange": ("I'd like to exchange this jacket for a medium size.", "我想把這件外套換成中號尺寸。", "swap, trade, switch"),
    "discount": ("Members receive a twenty percent discount on all seasonal drinks.", "會員購買所有季節飲品皆享八折優惠。", "reduction, markdown, rebate"),
    "convenient": ("Taking the MRT is much more convenient than driving downtown.", "搭捷運比開車進市區方便多了。", "handy, practical, accessible"),
    "comfortable": ("Make sure you wear comfortable shoes for walking around Kyoto.", "去京都逛街記得穿一雙好走的鞋子。", "cozy, relaxed, pleasant"),
    "familiar": ("Her voice sounded strangely familiar over the phone.", "她在電話裡的聲音聽起來莫名熟悉。", "recognizable, well-known"),
    "curious": ("I'm curious about how you learned to speak so fluently.", "我很好奇你是怎麼練到講得這麼流利的。", "inquisitive, interested, eager"),
    "grateful": ("I'm truly grateful for all your help this week.", "我真的很感謝你這週的幫忙。", "thankful, appreciative"),
    "anxious": ("He felt a bit anxious right before his first English presentation.", "他在第一次英文簡報前感到有點緊張。", "nervous, uneasy, worried"),
    "exhausted": ("After hiking for six hours, we were completely exhausted.", "爬了六小時的山之後，我們徹底精疲力盡了。", "worn out, drained, fatigued"),
    "impress": ("Her clear and structured answers really impressed the interviewers.", "她清晰又有條理的回答讓面試官印象深刻。", "amaze, inspire, awe"),
    "achieve": ("Small consistent steps help you achieve ambitious goals.", "持續的小步伐能幫助你達成遠大的目標。", "accomplish, attain, reach"),
    "improve": ("Listening to native podcasts every morning will steadily improve your ear.", "每天早上聽母語 Podcast 會穩步提升你的聽力。", "enhance, refine, upgrade"),
    "focus": ("Turning off notifications helps me focus during deep work.", "關掉通知能讓我在深度工作時保持專注。", "concentrate, center, zero in"),
    "manage": ("How do you manage to balance work and language study?", "你是怎麼兼顧工作和語言學習的？", "handle, cope, juggle"),
    "adapt": ("It takes a few weeks to adapt to a new time zone.", "適應新的時區通常需要幾週的時間。", "adjust, acclimatize, fit in"),
    "avoid": ("We left early to avoid the evening rush-hour traffic.", "我們提早出門以避開傍晚尖峰時段的車潮。", "evade, dodge, steer clear of"),
    "require": ("This position requires strong communication skills in English.", "這個職位需要良好的英文溝通能力。", "need, demand, call for"),
    "provide": ("The hotel provides free airport shuttle service every hour.", "這間飯店每小時提供免費機場接駁車服務。", "supply, offer, furnish"),
    "consider": ("Have you considered taking an online speaking course?", "你有考慮過上線上的口說課程嗎？", "contemplate, think over, weigh"),
    "mention": ("Did she mention what time the meeting starts tomorrow?", "她有提到明天會議幾點開始嗎？", "bring up, note, refer to"),
    "explain": ("Could you explain that grammar rule with a simple example?", "你能用一個簡單的例子解釋那個文法規則嗎？", "clarify, illustrate, describe"),
    "compare": ("It's helpful to compare your pronunciation with a native speaker's.", "把自己的發音和母語者比較非常有幫助。", "contrast, evaluate, measure"),
    "decide": ("We still haven't decided where to go for our summer vacation.", "我們還沒決定暑假要去哪裡度假。", "determine, choose, settle on"),
    "expect": ("I didn't expect the weather in Taipei to be so mild today.", "我沒料到台北今天的天氣這麼溫和。", "anticipate, foresee, predict"),
    "suggest": ("I suggest we review yesterday's mistakes before learning new words.", "我建議我們先複習昨天的錯題再學新單字。", "propose, recommend, advise"),
    "prepare": ("She spent the weekend preparing for her TOEFL speaking test.", "她整個週末都在準備托福口說考試。", "get ready, study, arrange"),
    "notice": ("Did you notice how naturally he used that idiom?", "你有注意到他用那個片語有多自然嗎？", "observe, spot, detect"),
    "realize": ("I just realized I left my passport at the hotel front desk.", "我剛才突然意識到我把護照忘在飯店櫃檯了。", "recognize, grasp, become aware"),
    "remember": ("Using words in sentences makes them much easier to remember.", "把單字放進句子裡使用會更容易記住。", "recall, retain, recollect"),
    "practice": ("Ten minutes of daily practice beats cramming once a week.", "每天練習十分鐘勝過每週臨時抱佛腳一次。", "rehearse, train, drill"),
    "solution": ("Brainstorming together led us to a surprisingly simple solution.", "大家一起腦力激盪讓我們找到了一個意外簡單的解法。", "answer, remedy, resolution"),
    "feature": ("My favorite feature is the Lock Screen vocabulary widget.", "我最喜歡的功能是鎖定畫面單字小工具。", "function, attribute, highlight"),
    "experience": ("Studying abroad was a truly unforgettable experience.", "出國留學是一段真正難忘的經歷。", "encounter, background, journey"),
    "environment": ("Creating a quiet environment makes reading much more enjoyable.", "營造安靜的環境能讓閱讀變得更加享受。", "surroundings, setting, atmosphere"),
    "culture": ("Night markets are a vibrant part of Taiwanese culture.", "夜市是台灣文化中充滿活力的一部分。", "heritage, tradition, lifestyle"),
    "essential": ("Good sleep is essential for consolidating long-term memory.", "良好的睡眠對鞏固長期記憶至關重要。", "vital, crucial, indispensable"),
    "effective": ("Active recall is far more effective than passive rereading.", "主動回想比被動重複閱讀有效得多。", "productive, impactful, efficient"),
    "accurate": ("Please double-check that all numbers in the report are accurate.", "請再次確認報告中的所有數字都是準確的。", "precise, exact, correct"),
    "reliable": ("We need a reliable internet connection for the client call.", "我們需要穩定的網路連線來進行客戶通話。", "dependable, trustworthy, solid"),
    "flexible": ("A flexible study schedule helps busy professionals stay consistent.", "彈性的學習計畫能幫助忙碌的上班族持之以恆。", "adaptable, versatile, adjustable"),
    "reasonable": ("The lunch set here is delicious and very reasonable in price.", "這裡的商業午餐既美味，價格又非常合理。", "fair, sensible, moderate"),
    "obvious": ("The difference between the two phrases becomes obvious in context.", "這兩個片語的差別放進語境裡就一目了然了。", "clear, evident, apparent"),
    "relevant": ("Focus on vocabulary that is directly relevant to your daily work.", "專注學習與你日常工作直接相關的詞彙。", "pertinent, applicable, related"),
    "significant": ("Even a ten-minute daily habit creates significant progress over a year.", "即使每天只花十分鐘，一年下來也能累積顯著的進步。", "major, notable, substantial"),
    "potential": ("This new workflow has huge potential to save our team hours.", "這個新流程有極大潛力能幫團隊省下數小時。", "capability, promise, possibility"),
    "maintain": ("Consistency is the secret to maintaining a long study streak.", "持之以恆是維持長期學習連勝紀錄的秘訣。", "keep up, preserve, sustain"),
    "encourage": ("A supportive partner can encourage you to keep speaking aloud.", "互相打氣的夥伴能鼓勵你持續開口說英文。", "motivate, inspire, uplift"),
    "persuade": ("Clear data helped her persuade the board to approve the launch.", "清楚的數據幫她說服董事會核准這次上線計畫。", "convince, sway, win over"),
    "summarize": ("Could you summarize the key takeaways from today's meeting?", "你能總結一下今天會議的重點嗎？", "recap, sum up, outline"),
    "clarify": ("Let me clarify one detail before we finalize the design.", "在我們定案設計前，讓我先釐清一個細節。", "explain, clear up, elucidate"),
    "implement": ("We plan to implement the new review feature next week.", "我們計畫在下週實作全新的複習功能。", "execute, carry out, deploy"),
    "evaluate": ("Let's evaluate the pros and cons of both options objectively.", "我們來客觀評估這兩個方案的優缺點吧。", "assess, appraise, review"),
    "collaborative": ("We thrive in a collaborative team where everyone shares ideas.", "我們在每個人都樂於分享想法的合作團隊中成長茁壯。", "cooperative, joint, collective"),
    "enthusiastic": ("The audience gave an enthusiastic response to the keynote.", "聽眾對這場主題演講給予了熱烈的回應。", "eager, passionate, excited"),
    "spontaneous": ("Sometimes a spontaneous weekend trip turns out to be the best memory.", "有時候一場說走就走的週末小旅行反而最難忘。", "impulsive, unplanned, natural"),
}

# Epop-style Real-Life Practical Phrases Deck (daily, travel, café, business, idioms)
REAL_LIFE_PHRASES = [
    # (phrase, ipa, pos, short_meaning, full_meaning, example_en, example_zh, synonyms, tags)
    ("figure out", "/ˈfɪɡjər aʊt/", "phr. v.", "弄清楚；想出辦法", "phr. v. 理解、弄清楚；找到解決方法", "Give me a minute to figure out how this ticket machine works.", "給我一分鐘，我研究一下這台售票機怎麼用。", "work out, solve, understand", "Epop 實戰片語 ・ 日常高頻"),
    ("make sense", "/meɪk sens/", "phr.", "有道理；合情合理", "phr. 講得通；有道理；容易理解", "Your explanation makes total sense now—thank you!", "你這樣解釋我完全懂了，謝謝你！", "be logical, add up", "Epop 實戰片語 ・ 日常高頻"),
    ("catch up", "/kætʃ ʌp/", "phr. v.", "敘舊；趕上進度", "phr. v. 聊聊近況敘舊；追上落後的進度", "It's been ages! Let's grab coffee and catch up soon.", "好久不見了！改天約喝杯咖啡敘敘舊吧。", "reconnect, get up to speed", "Epop 實戰片語 ・ 社交必備"),
    ("look forward to", "/lʊk ˈfɔːrwərd tuː/", "phr. v.", "期待；盼望（後接 V-ing）", "phr. v. 滿懷期待地盼望（注意 to 是介系詞，後面接名詞或 V-ing）", "I'm really looking forward to seeing you in Taipei next month.", "我非常期待下個月在台北見到你。", "anticipate, await eagerly", "Epop 實戰片語 ・ 職場與日常"),
    ("run out of", "/rʌn aʊt əv/", "phr. v.", "用完；耗盡", "phr. v. 把某物用光、沒有存貨了", "We're about to run out of coffee beans, so I'll buy some tonight.", "我們的咖啡豆快用完了，我今晚順便去買。", "use up, deplete, exhaust", "Epop 實戰片語 ・ 生活必備"),
    ("turn out", "/tɜːrn aʊt/", "phr. v.", "結果是；原來是", "phr. v. 最後證明是、結果變成（常出乎意料）", "The rainy morning turned out to be a sunny afternoon.", "原本下雨的早晨，結果下午放晴了。", "prove to be, end up", "Epop 實戰片語 ・ 高頻口語"),
    ("get used to", "/ɡet juːst tuː/", "phr.", "漸漸習慣（後接 V-ing）", "phr. 逐漸適應、習慣某件事", "You'll quickly get used to reading one new word on your Lock Screen.", "你很快就會習慣在鎖定畫面上每天看一個新單字。", "adapt to, become accustomed to", "Epop 實戰片語 ・ 日常高頻"),
    ("in charge of", "/ɪn tʃɑːrdʒ əv/", "phr.", "負責；掌管", "phr. 擔任某專案或事務的負責人", "Who is in charge of organizing the client dinner tonight?", "今晚的客戶晚宴是由誰負責安排的？", "responsible for, leading", "Epop 實戰片語 ・ 多益商務"),
    ("on the same page", "/ɒn ðə seɪm peɪdʒ/", "idiom", "達成共識；想法一致", "idiom 彼此對進度或想法有共同理解、步調一致", "Let's have a quick five-minute sync to make sure we're on the same page.", "我們快速對焦五分鐘，確保大家的想法一致。", "in agreement, aligned", "Epop 實戰片語 ・ 職場開會"),
    ("touch base", "/tʌtʃ beɪs/", "idiom", "簡短聯繫；確認進度", "idiom 跟對方簡短聯絡、更新一下近況或專案進度", "I just wanted to touch base before we send the proposal.", "在寄出提案前，我想先跟你簡短確認一下。", "check in, follow up", "Epop 實戰片語 ・ 職場商務"),
    ("follow up", "/ˈfɒloʊ ʌp/", "phr. v.", "跟進；後續追蹤", "phr. v. 針對先前討論的事項進行後續追蹤或回覆", "I'll follow up with an email summarizing our action items.", "我待會會寄一封信跟進，整理我們的待辦事項。", "check back, pursue", "Epop 實戰片語 ・ 職場商務"),
    ("put off", "/pʊt ɒf/", "phr. v.", "延後；拖延", "phr. v. 推遲、延期（常指不想做而一再拖延）", "Don't put off reviewing your mistakes until the night before the exam.", "別把複習錯題拖到考前最後一晚。", "postpone, delay, procrastinate", "Epop 實戰片語 ・ 考試高頻"),
    ("take advantage of", "/teɪk ədˈvæntɪdʒ əv/", "phr.", "善加利用；把握機會", "phr. 好好利用某個資源或機會（也可指佔便宜）", "Take advantage of your commute to practice listening for ten minutes.", "好好利用通勤時間練習十分鐘聽力吧。", "make use of, leverage", "Epop 實戰片語 ・ 日常商務"),
    ("keep in mind", "/kiːp ɪn maɪnd/", "phr.", "記住；銘記在心", "phr. 提醒自己或對方把某個重點放在心上", "Keep in mind that the museum closes at five on Sundays.", "記得這間博物館星期天五點就關門了。", "bear in mind, remember", "Epop 實戰片語 ・ 旅遊實用"),
    ("by the way", "/baɪ ðə weɪ/", "phr.", "順帶一提；對了", "phr. 轉換話題或補充額外資訊的口語連接詞", "By the way, do you need a ride to the airport tomorrow morning?", "對了，你明天早上需要順便載你去機場嗎？", "incidentally, speaking of which", "Epop 實戰片語 ・ 日常對話"),
    ("it depends", "/ɪt dɪˈpendz/", "phr.", "看情況；視情況而定", "phr. 沒有絕對答案，要看當時的條件而定", "Will we eat outside? It depends on whether it stops raining.", "我們要在戶外吃嗎？那要看雨有沒有停。", "that varies, conditionally", "Epop 實戰片語 ・ 口說萬用"),
    ("no wonder", "/noʊ ˈwʌndər/", "phr.", "難怪；怪不得", "phr. 表示恍然大悟、「原來如此、難怪會這樣」", "You've been practicing every morning—no wonder your accent improved!", "你每天早上都在練習，難怪你的口音進步這麼多！", "unsurprisingly, small wonder", "Epop 實戰片語 ・ 道地口語"),
    ("make up my mind", "/meɪk ʌp maɪ maɪnd/", "idiom", "下定決心；做好決定", "idiom 在多個選項間終於做出最後決定", "Everything on the menu looks great—I can't make up my mind!", "菜單上每樣看起來都好好吃，我決定不了要點什麼！", "decide, settle on", "Epop 實戰片語 ・ 餐廳旅遊"),
    ("hang in there", "/hæŋ ɪn ðer/", "idiom", "撐下去；別放棄", "idiom 鼓勵對方在辛苦或挫折時再堅持一下", "Hang in there! The first two weeks of any new habit are the hardest.", "再撐一下！養成任何新習慣的前兩週都是最難的。", "keep going, stay strong", "Epop 實戰片語 ・ 暖心鼓勵"),
    ("worth a shot", "/wɜːrθ ə ʃɒt/", "idiom", "值得一試", "idiom 就算不確定結果，試試看也沒損失、值得一試", "We might not get a window seat, but asking at check-in is worth a shot.", "不一定換得到靠窗座位，但報到時問一下值得一試。", "worth trying, why not try", "Epop 實戰片語 ・ 道地口語"),
    ("come up with", "/kʌm ʌp wɪð/", "phr. v.", "想出（點子／方案）", "phr. v. 腦力激盪後提出創意、答案或解決方案", "Our designer came up with a much cleaner layout for the home widget.", "我們的設計師想出了一個更簡潔的主畫面小工具排版。", "devise, think of, invent", "Epop 實戰片語 ・ 職場高頻"),
    ("bring up", "/brɪŋ ʌp/", "phr. v.", "提起（話題）；提出", "phr. v. 在對話或會議中主動提起某個主題", "I'm glad you brought up the budget question early.", "很高興你提早提出預算的問題。", "mention, raise, introduce", "Epop 實戰片語 ・ 會議溝通"),
    ("work out", "/wɜːrk aʊt/", "phr. v.", "健身；順利解決；計算出", "phr. v. 1. 運動健身 2. 事情最終順利解決", "Don't stress too much—everything will work out in the end.", "別壓力太大，最後一切都會順利解決的。", "succeed, exercise, resolve", "Epop 實戰片語 ・ 日常高頻"),
    ("end up", "/end ʌp/", "phr. v.", "結果變成；最後竟然", "phr. v. 經過一番過程，最後意外落得某種結果（後接 V-ing）", "We missed the last bus and ended up walking home under the stars.", "我們錯過了末班公車，最後在星空下散步回家。", "wind up, turn out", "Epop 實戰片語 ・ 敘事必備"),
    ("get along with", "/ɡet əˈlɒŋ wɪð/", "phr. v.", "與…相處融洽", "phr. v. 和某人處得來、關係融洽", "She gets along really well with everyone on the engineering team.", "她和工程團隊裡的每個人都相處得非常融洽。", "be on good terms with", "Epop 實戰片語 ・ 職場社交"),
    ("look into", "/lʊk ˈɪntuː/", "phr. v.", "調查；深入研究", "phr. v. 仔細查明原因或了解某個問題的細節", "Thanks for reporting that bug—I'll look into it right away.", "謝謝你回報這個問題，我馬上深入查看。", "investigate, examine, check", "Epop 實戰片語 ・ 客服與工程"),
    ("go through", "/ɡoʊ θruː/", "phr. v.", "經歷；仔細檢查一遍", "phr. v. 1. 經歷某段過程 2. 逐項檢視文件或清單", "Let's go through the slides one last time before the client arrives.", "在客戶抵達前，我們把簡報最後順一遍吧。", "review, experience, examine", "Epop 實戰片語 ・ 職場簡報"),
    ("cut down on", "/kʌt daʊn ɒn/", "phr. v.", "減少；削減（攝取或花費）", "phr. v. 刻意減少某件事的頻率或用量", "I'm trying to cut down on sugar by ordering unsweetened green tea.", "我正在試著減糖，所以改點無糖綠茶。", "reduce, scale back", "Epop 實戰片語 ・ 生活健康"),
    ("give it a try", "/ɡɪv ɪt ə traɪ/", "phr.", "試試看", "phr. 鼓勵自己或別人親自動手嘗試看看", "Speaking aloud feels shy at first, but give it a try for five days.", "一開始大聲唸英文會有點害羞，但給自己五天試試看吧。", "try it out, have a go", "Epop 實戰片語 ・ 道地口語"),
    ("take my time", "/teɪk maɪ taɪm/", "phr.", "慢慢來；不急", "phr. 從容不迫地做某件事，不用趕時間", "It's Sunday morning—take your time enjoying your breakfast.", "今天是週日早晨，慢慢享用你的早餐不用急。", "go slowly, not rush", "Epop 實戰片語 ・ 日常高頻"),
    ("break the ice", "/breɪk ði aɪs/", "idiom", "打破僵局；破冰", "idiom 在初次見面或尷尬場合主動開啟輕鬆對話", "Sharing a funny travel story is a great way to break the ice.", "分享一段有趣的旅行故事是很棒的破冰方式。", "ease tension, warm up", "Epop 實戰片語 ・ 社交面試"),
    ("hit the road", "/hɪt ðə roʊd/", "idiom", "出發上路；啟程", "idiom 開始一段旅程或動身離開", "We should hit the road before seven to beat the weekend traffic.", "我們應該七點前出發，避開週末車潮。", "set off, depart, head out", "Epop 實戰片語 ・ 旅遊必備"),
    ("wrap up", "/ræp ʌp/", "phr. v.", "收尾；結束會議或工作", "phr. v. 把手邊的討論、會議或任務順利結束", "Let's wrap up today's meeting and reconvene on Thursday.", "我們今天的會議就先到這裡收尾，星期四再開。", "conclude, finish up", "Epop 實戰片語 ・ 職場會議"),
    ("ahead of schedule", "/əˈhed əv ˈskedʒuːl/", "phr.", "比原定計畫提前", "phr. 進度超前、比預定時間更早完成", "Thanks to everyone's teamwork, the release shipped ahead of schedule.", "多虧大家的團隊合作，這個版本比原定時程提前發佈了。", "early, in advance", "Epop 實戰片語 ・ 多益必考"),
    ("in the long run", "/ɪn ðə lɒŋ rʌn/", "idiom", "從長遠來看", "idiom 眼光放遠、就長期結果而言", "Building a daily reading habit pays off hugely in the long run.", "養成每天閱讀的習慣，從長遠來看回報非常巨大。", "eventually, over time", "Epop 實戰片語 ・ 雅思托福"),
    ("for the time being", "/fɔːr ðə taɪm ˈbiːɪŋ/", "phr.", "暫時；目前先這樣", "phr. 在找到更長期解法之前，現階段先暫時如此", "Let's keep the current design for the time being and gather feedback.", "目前先維持這個設計，收集一下使用者回饋再調整。", "for now, temporarily", "Epop 實戰片語 ・ 商務溝通"),
    ("out of the blue", "/aʊt əv ðə bluː/", "idiom", "出乎意料地；突然間", "idiom 毫無預警、突然發生某件事", "An old college friend messaged me completely out of the blue today.", "一位大學老朋友今天突然傳訊息給我，真是意外驚喜。", "unexpectedly, suddenly", "Epop 實戰片語 ・ 美劇常用"),
    ("piece of cake", "/piːs əv keɪk/", "idiom", "小菜一碟；輕而易舉", "idiom 形容某件事非常簡單、毫不費力", "Once you practice the pattern twice, this grammar quiz is a piece of cake.", "只要練過兩次這個句型，這個文法測驗根本小菜一碟。", "effortless, a breeze", "Epop 實戰片語 ・ 經典慣用語"),
    ("call it a day", "/kɔːl ɪt ə deɪ/", "idiom", "今天先到這；收工", "idiom 決定結束今天的工作或練習，好好休息", "We've finished twenty cards already—let's call it a day!", "我們已經完成二十張字卡了，今天就先收工吧！", "stop for now, wrap up", "Epop 實戰片語 ・ 職場日常"),
    ("ring a bell", "/rɪŋ ə bel/", "idiom", "聽起來耳熟；有印象", "idiom 某個名字或詞彙聽起來很熟悉，但一時想不起細節", "That restaurant name rings a bell—did we go there last winter?", "那間餐廳的名字聽起來好耳熟，我們去年冬天有去過嗎？", "sound familiar", "Epop 實戰片語 ・ 道地口語"),
]


def main():
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    # 1. Enrich existing English words with curated bilingual examples
    updated = 0
    for word_lower, (ex_en, ex_zh, syn) in EXTRA_EXAMPLES.items():
        cur.execute(
            """
            UPDATE words
            SET example_en = CASE WHEN example_en = '' THEN ? ELSE example_en END,
                example_zh = CASE WHEN example_zh = '' THEN ? ELSE example_zh END,
                synonyms   = CASE WHEN synonyms   = '' THEN ? ELSE synonyms   END
            WHERE LOWER(word) = ? AND language = 'en'
            """,
            (ex_en, ex_zh, syn, word_lower),
        )
        updated += cur.rowcount

    # 2. Insert or refresh the Epop-style Real-Life Practical Phrases deck
    cur.execute("DELETE FROM words WHERE deck_id = 'phrases'")
    cur.execute("DELETE FROM decks WHERE id = 'phrases'")
    cur.execute(
        """
        INSERT INTO decks (id, name, subtitle, cefr, language, icon, accent_hex, sort_order, word_count)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            "phrases",
            "實戰生活與商務片語",
            "Epop 風格・美劇日常、旅遊、職場開會高頻表達",
            "片語",
            "en",
            "bubble.left.and.bubble.right.fill",
            "#EA580C",
            0,
            len(REAL_LIFE_PHRASES),
        ),
    )

    batch = []
    for idx, (phrase, ipa, pos, sm, fm, ex_en, ex_zh, syn, tags) in enumerate(REAL_LIFE_PHRASES, start=1):
        batch.append((
            "phrases", idx, phrase, ipa, "", pos, sm, fm, "",
            ex_en, ex_zh, syn, "", tags, "en"
        ))

    cur.executemany(
        """
        INSERT INTO words (
            deck_id, rank_in_deck, word, phonetic, romaji, pos,
            short_meaning, full_meaning, english_def, example_en, example_zh,
            synonyms, word_forms, tags, language
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        batch,
    )

    conn.commit()
    cur.execute("VACUUM")
    conn.commit()

    total_with_examples = cur.execute("SELECT COUNT(*) FROM words WHERE example_en != '' AND language = 'en'").fetchone()[0]
    total_words = cur.execute("SELECT COUNT(*) FROM words").fetchone()[0]
    print(f"Enriched {updated} existing English words + added {len(batch)} real-life phrases.")
    print(f"Total English entries with full bilingual examples: {total_with_examples}")
    print(f"Total database entries: {total_words} ({DB_PATH.stat().st_size / (1024*1024):.2f} MB)")
    conn.close()


if __name__ == "__main__":
    main()
