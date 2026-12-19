#!/usr/bin/env python3
"""
Build the compact, WidgetKit-friendly SQLite vocabulary database (vocab.sqlite)
for WidgetVocab (詞瞥) from GazeLex's ECDICT zh-TW prebuilt database plus
curated example sentences and expanded JLPT Japanese vocabulary.
"""

import gzip
import os
import re
import sqlite3
import tempfile
from pathlib import Path

SOURCE_DB_GZ = Path("/home/antigravity/shuweichou-code/GazeLex/app/src/main/assets/gazelex_prebuilt.db.z")
OUT_DB = Path("/home/antigravity/WidgetVocab/Shared/Resources/vocab.sqlite")

# Domain jargon prefixes from ECDICT that clutter widget previews
JARGON_LINE_RE = re.compile(r"^\s*\[(?:計|經|法|電|醫|化|體|建|機|生|數|物|軍|航|農|地|礦|林|水|商|音|美|宗|哲|心|語|文|史|政|社|體|天|氣)\]")
POS_RE = re.compile(r"^([a-z]{1,5}\.)\s*(.*)$")

# Very basic grammar stopwords to push to the back of A1 so widgets immediately show rich vocab
FUNCTION_WORDS = {
    "the", "be", "and", "of", "a", "in", "to", "have", "it", "i", "that", "for",
    "you", "he", "with", "on", "do", "say", "this", "they", "at", "but", "we",
    "his", "from", "not", "by", "she", "or", "as", "what", "go", "their", "can",
    "who", "get", "if", "would", "her", "all", "my", "make", "about", "know",
    "will", "up", "one", "me", "out", "so", "an", "am", "is", "are", "was", "were",
    "has", "had", "been", "him", "them", "us", "its", "our", "your", "no", "yes",
}

# Curated rich examples & synonyms for standout words across A1-C2
CURATED_EXAMPLES = {
    "serendipity": (
        "Finding that hidden café in Kyoto was pure serendipity.",
        "在京都偶然發現那間隱藏版咖啡廳，真是意外的美好驚喜。",
        "chance, fortune, luck"
    ),
    "resilient": (
        "Children are often more resilient than adults expect.",
        "孩子往往比大人想像中更有韌性。",
        "tough, adaptable, hardy"
    ),
    "ephemeral": (
        "Cherry blossoms are loved precisely because their beauty is ephemeral.",
        "櫻花之所以迷人，正是因為它的美麗轉瞬即逝。",
        "fleeting, brief, transient"
    ),
    "ubiquitous": (
        "Contactless payment has become ubiquitous in convenience stores.",
        "感應式支付在便利商店已經隨處可見。",
        "everywhere, pervasive, omnipresent"
    ),
    "pragmatic": (
        "We need a pragmatic solution that works within this quarter's budget.",
        "我們需要一個在本季預算內可行的務實方案。",
        "practical, realistic, sensible"
    ),
    "eloquent": (
        "She delivered an eloquent speech that moved the entire audience.",
        "她發表了一場動人心弦、極具說服力的演說。",
        "articulate, expressive, fluent"
    ),
    "meticulous": (
        "He kept meticulous notes throughout the six-month research project.",
        "在長達六個月的研究計畫中，他始終保持一絲不苟的筆記。",
        "thorough, careful, precise"
    ),
    "ambiguous": (
        "The contract wording was ambiguous and led to a misunderstanding.",
        "合約的措辭模稜兩可，因而引發了誤會。",
        "unclear, vague, equivocal"
    ),
    "sustainable": (
        "The company is shifting to sustainable packaging made from recycled fibers.",
        "這家公司正改用再生纖維製成的永續包裝。",
        "eco-friendly, viable, renewable"
    ),
    "collaborate": (
        "Designers and engineers collaborate closely before every product launch.",
        "設計師與工程師在每次產品發表前都會緊密合作。",
        "cooperate, partner, team up"
    ),
    "inevitable": (
        "With rapid technological change, continuous learning is inevitable.",
        "面對快速的科技變遷，持續學習是必然的趨勢。",
        "unavoidable, certain, inescapable"
    ),
    "alleviate": (
        "A short walk after lunch can help alleviate afternoon fatigue.",
        "午餐後散步一下有助於緩解午後的疲勞。",
        "ease, relieve, mitigate"
    ),
    "scrutinize": (
        "Auditors carefully scrutinize every financial report before approval.",
        "稽核人員在核准前會仔細審查每一份財務報告。",
        "examine, inspect, analyze"
    ),
    "candid": (
        "Thank you for your candid feedback on my presentation.",
        "謝謝你對我的簡報提出坦誠的回饋。",
        "frank, honest, straightforward"
    ),
    "catalyst": (
        "The scholarship served as a catalyst for her career in neuroscience.",
        "這筆獎學金成為她投入神經科學職涯的催化劑。",
        "spark, trigger, stimulus"
    ),
    "comprehend": (
        "It took a few minutes to fully comprehend the scale of the discovery.",
        "花了幾分鐘才完全理解這項發現的重大意義。",
        "understand, grasp, fathom"
    ),
    "diverse": (
        "Taipei offers a remarkably diverse culinary scene from night markets to fine dining.",
        "台北擁有極為多元的飲食文化，從夜市到精緻料理應有盡有。",
        "varied, multicultural, eclectic"
    ),
    "empathy": (
        "Great product design begins with genuine empathy for everyday users.",
        "優秀的產品設計始於對日常使用者的真誠同理心。",
        "compassion, understanding, sensitivity"
    ),
    "fluctuate": (
        "Flight prices tend to fluctuate sharply during holiday seasons.",
        "機票價格在連假期間往往會大幅波動。",
        "vary, shift, oscillate"
    ),
    "gratitude": (
        "Writing down three things each night helps cultivate daily gratitude.",
        "每晚寫下三件小事有助於培養日常的感恩之心。",
        "thankfulness, appreciation"
    ),
    "hypothesis": (
        "The team ran three experiments to test their initial hypothesis.",
        "研究團隊進行了三項實驗來驗證他們最初的假設。",
        "theory, assumption, premise"
    ),
    "incentive": (
        "Flexible hours proved to be a strong incentive for top candidates.",
        "彈性工時對頂尖求職者來說是極具吸引力的誘因。",
        "motivation, reward, stimulus"
    ),
    "juxtapose": (
        "The exhibition juxtaposes traditional calligraphy with digital projection.",
        "這場展覽將傳統書法與數位投影並列呈現。",
        "contrast, place side by side"
    ),
    "lucid": (
        "Her lucid explanation made quantum computing feel approachable.",
        "她條理清晰的解釋讓量子運算變得平易近人。",
        "clear, coherent, intelligible"
    ),
    "momentum": (
        "After the first milestone, the whole team gained tremendous momentum.",
        "完成第一個里程碑後，整個團隊士氣大振、進展神速。",
        "impetus, drive, energy"
    ),
    "nuance": (
        "Translating poetry requires capturing every subtle emotional nuance.",
        "翻譯詩歌需要捕捉每一個細微的情感層次。",
        "subtlety, shade, distinction"
    ),
    "optimistic": (
        "Despite early setbacks, she remained optimistic about the outcome.",
        "儘管初期遭遇挫折，她對結果依然保持樂觀。",
        "hopeful, positive, upbeat"
    ),
    "paradigm": (
        "Remote work created a new paradigm for how global teams operate.",
        "遠距工作為跨國團隊的運作方式建立了全新典範。",
        "model, framework, pattern"
    ),
    "quintessential": (
        "Beef noodle soup is the quintessential Taiwanese comfort food.",
        "牛肉麵是最具代表性的台灣國民美食。",
        "classic, archetypal, definitive"
    ),
    "redundant": (
        "We removed redundant steps from the onboarding flow to save time.",
        "我們移除了新手引導流程中多餘的步驟以節省時間。",
        "superfluous, unnecessary, repetitive"
    ),
    "subtle": (
        "There is a subtle aroma of roasted oolong tea in the air.",
        "空氣中飄散著淡淡的焙火烏龍茶香。",
        "delicate, understated, faint"
    ),
    "tangible": (
        "Customers want to see tangible improvements in battery life.",
        "消費者希望能看到電池續航力有實際可感的提升。",
        "concrete, real, measurable"
    ),
    "unanimous": (
        "The committee reached a unanimous decision within twenty minutes.",
        "委員會在二十分鐘內便達成了一致決議。",
        "united, agreed, undivided"
    ),
    "versatile": (
        "A lightweight trench coat is the most versatile piece for spring travel.",
        "輕薄風衣是春季旅行最百搭實用的單品。",
        "adaptable, flexible, multipurpose"
    ),
    "wanderlust": (
        "Looking at mountain photographs always sparks my wanderlust.",
        "看著山景照片總會點燃我對旅行的渴望。",
        "travel bug, itchy feet"
    ),
    "zealous": (
        "Zealous volunteers helped clean the entire coastline before noon.",
        "熱忱的志工在中午前就幫忙清理完整段海岸線。",
        "passionate, ardent, enthusiastic"
    ),
    "matter": (
        "Small daily habits matter far more than occasional bursts of effort.",
        "每天微小的習慣遠比偶爾一次的衝刺更重要。",
        "count, signify, issue"
    ),
    "major": (
        "Renewable energy is playing a major role in reducing carbon emissions.",
        "再生能源在減少碳排放方面正扮演關鍵角色。",
        "primary, principal, significant"
    ),
    "economic": (
        "Public transit investment brings long-term economic benefits to cities.",
        "投資大眾運輸能為城市帶來長期的經濟效益。",
        "financial, fiscal, commercial"
    ),
    "profile": (
        "The magazine published an in-depth profile of the young architect.",
        "雜誌刊登了一篇關於這位年輕建築師的深度專訪。",
        "portrait, overview, biography"
    ),
    "dominant": (
        "Convenience and reliability remain the dominant factors for commuters.",
        "便利性與穩定度仍是通勤族最主要的考量因素。",
        "leading, prevailing, primary"
    ),
    "conviction": (
        "She spoke with quiet conviction about protecting local wetlands.",
        "她語氣平和卻充滿信念地談論保護在地濕地的重要性。",
        "belief, certainty, resolve"
    ),
    "surveillance": (
        "Strict privacy laws regulate how public surveillance data may be stored.",
        "嚴格的隱私法規規範了公共監控資料的保存方式。",
        "monitoring, observation, oversight"
    ),
    "innovation": (
        "Meaningful innovation solves a real frustration people face every day.",
        "有意義的創新能解決人們日常生活中真正遇到的困擾。",
        "breakthrough, invention, creativity"
    ),
    "perspective": (
        "Traveling solo often gives you a fresh perspective on your routine.",
        "獨自旅行常能讓你用全新視角看待自己的日常生活。",
        "viewpoint, outlook, angle"
    ),
    "strategy": (
        "Reviewing five words every morning is a simple yet effective strategy.",
        "每天早上複習五個單字是個簡單卻有效的策略。",
        "plan, approach, tactic"
    ),
    "challenge": (
        "Learning a new language is a rewarding challenge at any age.",
        "無論在什麼年紀，學習新語言都是很有成就感的挑戰。",
        "test, hurdle, endeavor"
    ),
    "opportunity": (
        "Every setback can quietly open the door to an unexpected opportunity.",
        "每一次挫折都可能悄悄開啟通往意想不到機會的大門。",
        "chance, opening, prospect"
    ),
    "confident": (
        "Practicing aloud for five minutes a day helps you sound more confident.",
        "每天大聲朗讀五分鐘能讓你開口時更有自信。",
        "assured, poised, self-reliant"
    ),
    "efficient": (
        "Spaced repetition is one of the most efficient ways to retain vocabulary.",
        "間隔重複是記住單字最有效率的方法之一。",
        "effective, streamlined, productive"
    ),
}

# Curated 100+ JLPT Japanese words with accurate Furigana (hiragana), Romaji, zh-TW meaning, and example
JLPT_WORDS = [
    # (word, hiragana, romaji, pos, meaning_zh, example_jp, example_zh, level_tag)
    ("約束", "やくそく", "yakusoku", "名詞・スル", "約定；承諾", "友達と週末に会う約束をした。", "和朋友約好了週末見面。", "JLPT N4"),
    ("準備", "じゅんび", "junbi", "名詞・スル", "準備；籌備", "旅行の準備はもう終わりましたか。", "旅行的準備已經完成了嗎？", "JLPT N4"),
    ("経験", "けいけん", "keiken", "名詞・スル", "經驗；經歷", "海外で働いた経験があります。", "我有在海外工作的經驗。", "JLPT N4"),
    ("習慣", "しゅうかん", "shuukan", "名詞", "習慣", "毎朝コーヒーを飲むのが習慣です。", "每天早上喝咖啡是我的習慣。", "JLPT N4"),
    ("季節", "きせつ", "kisetsu", "名詞", "季節", "一年の中で秋が一番好きな季節です。", "一年當中我最喜歡的季節是秋天。", "JLPT N4"),
    ("景色", "けしき", "keshiki", "名詞", "風景；景色", "山頂から見る景色は本当に美しい。", "從山頂俯瞰的景色真的很美。", "JLPT N4"),
    ("天気", "てんき", "tenki", "名詞", "天氣", "今日は天気がいいので散歩しましょう。", "今天天氣很好，我們去散步吧。", "JLPT N5"),
    ("時間", "じかん", "jikan", "名詞", "時間", "もう少し時間があれば助かります。", "如果能再多一點時間就太好了。", "JLPT N5"),
    ("気持ち", "きもち", "kimochi", "名詞", "心情；感受", "相手の気持ちを考えることが大切だ。", "替對方的心情著想很重要。", "JLPT N4"),
    ("笑顔", "えがお", "egao", "名詞", "笑容；笑臉", "彼女の笑顔を見ると元気が出る。", "看到她的笑容就覺得充滿元氣。", "JLPT N3"),
    ("努力", "どりょく", "doryoku", "名詞・スル", "努力", "毎日の小さな努力が大きな結果を生む。", "每天微小的努力會帶來巨大的成果。", "JLPT N3"),
    ("目標", "もくひょう", "mokuhyou", "名詞", "目標", "今年の目標は日本語で本を一冊読むことだ。", "今年的目標是用日文讀完一本書。", "JLPT N3"),
    ("成功", "せいこう", "seikou", "名詞・スル", "成功", "チームの協力のおかげでプロジェクトが成功した。", "多虧團隊合作，專案順利成功了。", "JLPT N3"),
    ("挑戦", "ちょうせん", "chousen", "名詞・スル", "挑戰", "新しい分野に挑戦してみたい。", "我想嘗試挑戰全新的領域。", "JLPT N3"),
    ("感謝", "かんしゃ", "kansha", "名詞・スル", "感謝；感激", "いつも支えてくれて心から感謝しています。", "衷心感謝你一直以來的支持。", "JLPT N3"),
    ("安心", "あんしん", "anshin", "名詞・スル", "安心；放心", "無事に着いたと聞いて安心しました。", "聽說平安抵達了我就放心了。", "JLPT N4"),
    ("心配", "しんぱい", "shinpai", "名詞・スル", "擔心；憂慮", "そんなに心配しなくても大丈夫ですよ。", "不用那麼擔心，沒問題的。", "JLPT N4"),
    ("丁寧", "ていねい", "teinei", "な形容詞", "親切有禮；仔細周到", "店員さんがとても丁寧に説明してくれた。", "店員非常仔細有禮地替我說明。", "JLPT N4"),
    ("便利", "べんり", "benri", "な形容詞", "方便；便利", "駅の近くに住むと通勤がとても便利だ。", "住在車站附近通勤非常方便。", "JLPT N5"),
    ("大切", "たいせつ", "taisetsu", "な形容詞", "重要；珍貴", "家族と過ごす時間を大切にしている。", "我很珍惜和家人相處的時光。", "JLPT N5"),
    ("静か", "しずか", "shizuka", "な形容詞", "安靜；寧靜", "早朝の公園はとても静かで気持ちがいい。", "清晨的公園非常安靜舒服。", "JLPT N5"),
    ("元気", "げんき", "genki", "な形容詞・名詞", "有精神；健康", "お久しぶりです、お元気ですか。", "好久不見，你最近好嗎？", "JLPT N5"),
    ("素敵", "すてき", "suteki", "な形容詞", "極好的；迷人的", "とても素敵なカフェを見つけました。", "我找到了一間非常棒的咖啡廳。", "JLPT N3"),
    ("不思議", "ふしぎ", "fushigi", "な形容詞", "不可思議；奇妙", "何度見ても不思議な現象だ。", "不管看幾次都覺得是很奇妙的現象。", "JLPT N3"),
    ("複雑", "ふくざつ", "fukuzatsu", "な形容詞", "複雜", "この問題は見た目よりずっと複雑だ。", "這個問題比看起來複雜得多。", "JLPT N4"),
    ("簡単", "かんたん", "kantan", "な形容詞", "簡單；容易", "このアプリは操作がとても簡単です。", "這個 App 操作起來非常簡單。", "JLPT N4"),
    ("必要", "ひつよう", "hitsuyou", "な形容詞・名詞", "必要；需要", "十分な睡眠は健康に必要です。", "充足的睡眠對健康是必要的。", "JLPT N4"),
    ("自由", "じゆう", "jiyuu", "な形容詞・名詞", "自由", "休日は自由に好きな本を読める。", "假日可以自由地讀喜歡的書。", "JLPT N4"),
    ("特別", "とくべつ", "tokubetsu", "な形容詞", "特別；特殊", "今日は特別な日なのでケーキを買った。", "今天是特別的日子，所以買了蛋糕。", "JLPT N4"),
    ("自然", "しぜん", "shizen", "名詞・な形容詞", "自然；大自然", "週末は自然の中でゆっくり休みたい。", "週末想在大自然中好好放鬆。", "JLPT N3"),
    ("調べる", "しらべる", "shiraberu", "他動詞", "查詢；調查", "知らない単語をすぐ辞書で調べる。", "遇到不認識的單字立刻查字典。", "JLPT N4"),
    ("覚える", "おぼえる", "oboeru", "他動詞", "記住；學會", "一日十個ずつ新しい単語を覚える。", "每天記住十個新單字。", "JLPT N5"),
    ("忘れる", "わすれる", "wasureru", "他動詞", "忘記", "忘れる前に復習するのが効果的だ。", "在忘記之前複習最有效果。", "JLPT N5"),
    ("決める", "きめる", "kimeru", "他動詞", "決定", "次の旅行先をまだ決めていません。", "還沒決定下一次旅行的目的地。", "JLPT N4"),
    ("続ける", "つづける", "tsuzukeru", "他動詞", "持續；繼續", "毎日五分でも勉強を続けることが大事だ。", "就算每天只有五分鐘，持續學習也很重要。", "JLPT N4"),
    ("始める", "はじめる", "hajimeru", "他動詞", "開始", "今年から朝のジョギングを始めました。", "從今年開始養成晨跑的習慣。", "JLPT N4"),
    ("終わる", "おわる", "owaru", "自動詞", "結束；完成", "会議は午後三時に終わる予定です。", "會議預計下午三點結束。", "JLPT N5"),
    ("届く", "とどく", "todoku", "自動詞", "送達；收到", "注文した荷物がさっき届きました。", "訂購的包裹剛剛送到了。", "JLPT N4"),
    ("選ぶ", "えらぶ", "erabu", "他動詞", "選擇；挑選", "自分のレベルに合った単語帳を選ぶ。", "挑選符合自己程度的單字本。", "JLPT N4"),
    ("伝える", "つたえる", "tsutaeru", "他動詞", "傳達；轉告", "感謝の気持ちを言葉で伝える。", "用言語傳達感謝的心情。", "JLPT N4"),
    ("変わる", "かわる", "kawaru", "自動詞", "改變；變化", "季節が変わると空気の匂いも変わる。", "季節轉換時，空氣的氣味也會跟著改變。", "JLPT N4"),
    ("気づく", "きづく", "kizuku", "自動詞", "察覺；注意到", "小さな変化にすぐ気づく人になりたい。", "我想成為能敏銳察覺微小變化的人。", "JLPT N3"),
    ("信じる", "しんじる", "shinjiru", "他動詞", "相信；信任", "自分の可能性を信じて前に進もう。", "相信自己的可能性，繼續前進吧。", "JLPT N3"),
    ("比べる", "くらべる", "kuraberu", "他動詞", "比較", "去年と比べるとかなり上達した。", "和去年相比進步了非常多。", "JLPT N4"),
    ("集める", "あつめる", "atsumeru", "他動詞", "收集；彙整", "好きな表現をノートに集めている。", "我把喜歡的表達方式都收集在筆記本裡。", "JLPT N4"),
    ("守る", "まもる", "mamoru", "他動詞", "遵守；守護", "約束を守ることは信頼の基本です。", "遵守約定是建立信任的基礎。", "JLPT N3"),
    ("願う", "ねがう", "negau", "他動詞", "祈願；希望", "皆さんの健康と幸せを願っています。", "祝願大家健康幸福。", "JLPT N3"),
    ("楽しむ", "たのしむ", "tanoshimu", "他動詞", "享受；樂在其中", "過程そのものを楽しむのが長続きのコツだ。", "享受過程本身就是能持久的秘訣。", "JLPT N4"),
    ("休む", "やすむ", "yasumu", "自動詞", "休息；請假", "疲れたときは無理せず少し休もう。", "累的時候不要勉強，稍微休息一下吧。", "JLPT N5"),
    ("歩く", "あるく", "aruku", "自動詞", "走路；步行", "一駅分だけでも毎日歩くようにしている。", "我試著每天至少走一站的距離。", "JLPT N5"),
    ("図書館", "としょかん", "toshokan", "名詞", "圖書館", "週末は図書館で静かに読書をする。", "週末在圖書館安靜地看書。", "JLPT N5"),
    ("美術館", "びじゅつかん", "bijutsukan", "名詞", "美術館", "新しくできた美術館へ行ってみた。", "我去參觀了新開幕的美術館。", "JLPT N4"),
    ("新幹線", "しんかんせん", "shinkansen", "名詞", "新幹線", "新幹線なら東京から京都まで約二時間だ。", "搭新幹線從東京到京都大約兩小時。", "JLPT N4"),
    ("空港", "くうこう", "kuukou", "名詞", "機場", "出発の二時間前に空港へ着いた。", "在起飛前兩小時抵達了機場。", "JLPT N4"),
    ("予約", "よやく", "yoyaku", "名詞・スル", "預約；訂位", "人気のレストランなので事前に予約した。", "因為是人氣餐廳，所以事先訂位了。", "JLPT N4"),
    ("案内", "あんない", "annai", "名詞・スル", "導覽；引路", "台北のおすすめスポットを案内します。", "我來帶你逛逛台北推薦的景點。", "JLPT N4"),
    ("連絡", "れんらく", "renraku", "名詞・スル", "聯絡；聯繫", "着いたらメッセージで連絡してください。", "抵達後請傳訊息聯絡我。", "JLPT N4"),
    ("相談", "そうだん", "soudan", "名詞・スル", "商量；諮詢", "迷ったときは信頼できる友人に相談する。", "猶豫不決時我會找信任的朋友商量。", "JLPT N4"),
    ("説明", "せつめい", "setsumei", "名詞・スル", "說明；解釋", "図を使って分かりやすく説明した。", "用圖表清楚易懂地做了說明。", "JLPT N4"),
    ("意見", "いけん", "iken", "名詞", "意見；看法", "いろいろな人の意見を聞くのは勉強になる。", "聽取不同人的意見很有收穫。", "JLPT N4"),
    ("理由", "りゆう", "riyuu", "名詞", "理由；原因", "日本語を学び始めた理由は何ですか。", "你開始學日文的理由是什麼？", "JLPT N4"),
    ("関係", "かんけい", "kankei", "名詞", "關係；關聯", "食事と睡眠には深い関係がある。", "飲食和睡眠之間有很深的關聯。", "JLPT N4"),
    ("影響", "えいきょう", "eikyou", "名詞・スル", "影響", "その一冊の本が私の人生に大きな影響を与えた。", "那本書對我的人生產生了深遠的影響。", "JLPT N3"),
    ("記憶", "きおく", "kioku", "名詞・スル", "記憶", "声に出して読むと記憶に残りやすい。", "唸出聲音來會更容易留在記憶中。", "JLPT N3"),
    ("集中", "しゅうちゅう", "shuuchuu", "名詞・スル", "專注；集中", "スマホを置くと仕事に集中できる。", "放下手機就能更專注於工作。", "JLPT N3"),
    ("工夫", "くふう", "kufuu", "名詞・スル", "巧思；下功夫改進", "楽しく学べるように少し工夫してみた。", "為了學得更開心，我花了一點巧思。", "JLPT N3"),
    ("発見", "はっけん", "hakken", "名詞・スル", "發現", "毎日の通勤路にも新しい発見がある。", "就連每天的通勤路上也有新發現。", "JLPT N3"),
    ("感動", "かんどう", "kandou", "名詞・スル", "感動", "夕焼けの美しさに思わず感動した。", "我不禁被晚霞的美深深感動了。", "JLPT N3"),
    ("興味", "きょうみ", "kyoumi", "名詞", "興趣", "昔から建築とデザインに興味があります。", "我從以前就對建築和設計很有興趣。", "JLPT N4"),
    ("趣味", "しゅみ", "shumi", "名詞", "嗜好；休閒興趣", "趣味は写真撮影とカフェ巡りです。", "我的興趣是攝影和探訪咖啡廳。", "JLPT N4"),
    ("料理", "りょうり", "ryouri", "名詞・スル", "料理；烹飪", "週末はゆっくり手料理を作るのが好きだ。", "週末喜歡慢慢親手做料理。", "JLPT N5"),
    ("季節感", "きせつかん", "kisetsukan", "名詞", "季節感", "日本の和菓子は季節感を大切にしている。", "日本的和菓子非常重視季節感。", "JLPT N2"),
    ("雰囲気", "ふんいき", "fun'iki", "名詞", "氣氛；氛圍", "木の温もりがある落ち着いた雰囲気の店だ。", "這是一間帶有木質溫潤感的沉靜小店。", "JLPT N3"),
    ("思い出", "おもいで", "omoide", "名詞", "回憶", "京都で過ごした秋は一生の思い出になった。", "在京都度過的秋天成為一輩子的回憶。", "JLPT N3"),
    ("日常", "にちじょう", "nichijou", "名詞", "日常；日常生活", "何気ない日常の中に幸せがある。", "平淡的日常之中就藏著幸福。", "JLPT N3"),
    ("未来", "みらい", "mirai", "名詞", "未來", "今日の選択が未来をつくっていく。", "今天的選擇會一步步形塑未來。", "JLPT N3"),
    ("言葉", "ことば", "kotoba", "名詞", "語言；話語；詞彙", "新しい言葉を知ると世界が広がる。", "認識新詞彙就能讓眼界更開闊。", "JLPT N5"),
    ("発音", "はつおん", "hatsuon", "名詞・スル", "發音", "ネイティブの音声を聞いて発音を練習する。", "聽母語人士的音檔來練習發音。", "JLPT N4"),
    ("意味", "いみ", "imi", "名詞", "意思；意義", "文脈から単語の意味を推測してみよう。", "試著從上下文推測單字的意思吧。", "JLPT N5"),
    ("例文", "れいぶん", "reibun", "名詞", "例句", "例文と一緒に覚えると使い方が身につく。", "搭配例句一起背就能掌握實際用法。", "JLPT N3"),
    ("復習", "ふくしゅう", "fukushuu", "名詞・スル", "複習", "寝る前の五分で今日の単語を復習しよう。", "睡前花五分鐘複習今天的單字吧。", "JLPT N4"),
    ("予習", "よしゅう", "yoshuu", "名詞・スル", "預習", "明日の授業のページを軽く予習した。", "稍微預習了明天上課的內容。", "JLPT N4"),
    ("成長", "せいちょう", "seichou", "名詞・スル", "成長", "少しずつでも毎日成長を感じたい。", "即使只有一點點，也想每天感受到自己的成長。", "JLPT N3"),
    ("自信", "じしん", "jishin", "名詞", "自信", "練習を重ねることで少しずつ自信がついた。", "透過不斷練習，漸漸累積了自信。", "JLPT N3"),
    ("信頼", "しんらい", "shinrai", "名詞・スル", "信賴；信任", "長年の誠実な対応が信頼につながる。", "長年誠懇的態度能累積深厚的信賴。", "JLPT N3"),
    ("協力", "きょうりょく", "kyouryoku", "名詞・スル", "合作；協力", "みんなで協力すれば必ず乗り越えられる。", "只要大家同心協力，一定能克服難關。", "JLPT N3"),
    ("解決", "かいけつ", "kaiketsu", "名詞・スル", "解決", "話し合いのおかげで問題が無事に解決した。", "多虧充分溝通，問題順利獲得解決。", "JLPT N3"),
    ("計画", "けいかく", "keikaku", "名詞・スル", "計畫", "無理のない学習計画を立てることが大切だ。", "制定不會過度勉強的學習計畫很重要。", "JLPT N4"),
    ("確認", "かくにん", "kakunin", "名詞・スル", "確認", "送信する前に内容をもう一度確認しよう。", "寄出前再確認一次內容吧。", "JLPT N3"),
    ("比較", "ひかく", "hikaku", "名詞・スル", "比較", "二つの案の長所と短所を比較してみた。", "試著比較了兩個方案的優缺點。", "JLPT N3"),
    ("表現", "ひょうげん", "hyougen", "名詞・スル", "表達；表現", "自然な日本語の表現を身につけたい。", "想學會更自然的日語表達方式。", "JLPT N3"),
    ("印象", "いんしょう", "inshou", "名詞", "印象", "初めて会ったときの穏やかな印象が残っている。", "初次見面時他溫和的印象依然留在腦海裡。", "JLPT N3"),
    ("景色", "けしき", "keshiki", "名詞", "景色", "窓から海が見える景色に癒やされた。", "從窗戶望見大海的景色讓人倍感療癒。", "JLPT N4"),
    ("散歩", "さんぽ", "sanpo", "名詞・スル", "散步", "夕方に川沿いを散歩するのが日課です。", "傍晚沿著河岸散步是我的每日習慣。", "JLPT N5"),
    ("季節風", "きせつふう", "kisetsufuu", "名詞", "季風", "台湾の冬は北東の季節風が強く吹く。", "台灣冬天東北季風吹得很強。", "JLPT N2"),
    ("桜", "さくら", "sakura", "名詞", "櫻花", "春になると公園の桜が一斉に咲く。", "一到春天，公園的櫻花便齊聲綻放。", "JLPT N5"),
    ("紅葉", "こうよう", "kouyou", "名詞", "紅葉；楓葉", "十一月の京都は紅葉が見頃を迎える。", "十一月的京都正值賞楓最佳時節。", "JLPT N3"),
    ("温泉", "おんせん", "onsen", "名詞", "溫泉", "寒い日に温泉に入ると心まで温まる。", "冷天泡進溫泉裡，連心都暖了起來。", "JLPT N4"),
    ("星空", "ほしぞら", "hoshizora", "名詞", "星空", "山の夜は満天の星空が広がっていた。", "山裡的夜晚展開了滿天星斗。", "JLPT N3"),
    ("朝焼け", "あさやけ", "asayake", "名詞", "朝霞；晨曦", "早起きしたおかげで美しい朝焼けを見られた。", "多虧早起，才能看到如此美麗的朝霞。", "JLPT N2"),
    ("一期一会", "いちごいちえ", "ichigo-ichie", "四字熟語", "一生一次的相遇；珍惜當下", "旅先での出会いはまさに一期一会だ。", "旅途中的每一次相遇都是難得的一期一會。", "JLPT N2"),
    ("木漏れ日", "こもれび", "komorebi", "名詞", "從樹葉縫隙灑落的陽光", "森の中を歩くと柔らかな木漏れ日が差し込む。", "走在森林裡，柔和的陽光從葉縫間灑落。", "JLPT N2"),
]


def clean_meaning(raw: str) -> tuple[str, str, str]:
    """
    Returns (pos, short_meaning_for_widget, full_meaning_clean).
    Strips domain jargon lines like [計] / [經] / [法] from widget short_meaning.
    """
    lines = [ln.strip() for ln in raw.replace("\r\n", "\n").split("\n") if ln.strip()]
    primary_lines = [ln for ln in lines if not JARGON_LINE_RE.match(ln)]
    if not primary_lines:
        primary_lines = lines

    pos = ""
    short_parts = []
    for ln in primary_lines[:2]:
        m = POS_RE.match(ln)
        if m:
            if not pos:
                pos = m.group(1)
            body = m.group(2).strip()
        else:
            body = ln
        # Keep first 3 comma/semicolon senses for clean widget display
        senses = [s.strip() for s in re.split(r"[,，;；]", body) if s.strip()]
        if senses:
            short_parts.append("、".join(senses[:3]))

    short_meaning = "；".join(short_parts[:2])
    if len(short_meaning) > 42:
        short_meaning = short_meaning[:41].rstrip("、；, ") + "…"

    full_clean = "\n".join(primary_lines[:4])
    return pos, short_meaning, full_clean


def parse_example_field(raw: str) -> tuple[str, str]:
    """
    GazeLex ECDICT stored English definition + '詞形：...' inside `example`.
    Splits cleanly into (english_def, word_forms).
    """
    if not raw:
        return "", ""
    lines = [ln.strip() for ln in raw.replace("\r\n", "\n").split("\n") if ln.strip()]
    eng_lines = []
    forms = ""
    for ln in lines:
        if ln.startswith("詞形：") or ln.startswith("詞形:"):
            forms = ln.replace("詞形：", "").replace("詞形:", "").strip()
        else:
            eng_lines.append(ln)
    eng_def = " ".join(eng_lines).strip()
    # Clean truncated weird fragments
    if len(eng_def) < 8:
        eng_def = ""
    return eng_def, forms


CURATED_OVERRIDES = {
    "pragmatic": ("/præɡˈmætɪk/", "adj.", "務實的；講求實效的", "adj. 務實的；實用主義的；講求實效的"),
    "empathy": ("/ˈempəθi/", "n.", "同理心；感同身受", "n. 同理心；移情作用；感同身受的能力"),
    "collaborate": ("/kəˈlæbəreɪt/", "v.", "合作；協作", "vi. 合作；共同參與；協作"),
    "tangible": ("/ˈtændʒəbl/", "adj.", "實際的；具體可感的；有形的", "adj. 有形的；實際可感的；具體明確的"),
    "resilient": ("/rɪˈzɪliənt/", "adj.", "有韌性的；能迅速復原的", "adj. 有韌性的；適應力強的；能迅速恢復的"),
    "nuance": ("/ˈnjuːɑːns/", "n.", "細微差別；微妙之處", "n. 細微差別；情感或語氣的微妙層次"),
}


def normalize_ipa(raw: str) -> str:
    s = raw.strip()
    if not s:
        return ""
    if not (s.startswith("/") and s.endswith("/")):
        s = "/" + s.strip("/") + "/"
    # Fix ECDICT legacy font artifacts to clean Unicode IPA
    s = (
        s.replace("ә", "ə")
        .replace("є", "ɛ")
        .replace("^", "ɡ")
        .replace("'", "ˈ")
        .replace(":", "ː")
    )
    s = re.sub(r"(?<=[/a-zɪʊəɛæɒʌŋʃʒθðː])\.(?=[a-zɪʊəɛæɒʌŋʃʒθð])", "ˌ", s)
    s = s.replace("/.", "/ˌ")
    return s


def main():
    OUT_DB.parent.mkdir(parents=True, exist_ok=True)
    if OUT_DB.exists():
        OUT_DB.unlink()

    with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tmp:
        with gzip.open(SOURCE_DB_GZ, "rb") as gz:
            tmp.write(gz.read())
        src_path = tmp.name

    try:
        src = sqlite3.connect(src_path)
        scur = src.cursor()

        dst = sqlite3.connect(OUT_DB)
        dcur = dst.cursor()

        dcur.executescript("""
            CREATE TABLE decks (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                subtitle TEXT NOT NULL,
                cefr TEXT NOT NULL,
                language TEXT NOT NULL,
                icon TEXT NOT NULL,
                accent_hex TEXT NOT NULL,
                sort_order INTEGER NOT NULL,
                word_count INTEGER NOT NULL DEFAULT 0
            );

            CREATE TABLE words (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                deck_id TEXT NOT NULL,
                rank_in_deck INTEGER NOT NULL,
                word TEXT NOT NULL,
                phonetic TEXT NOT NULL DEFAULT '',
                romaji TEXT NOT NULL DEFAULT '',
                pos TEXT NOT NULL DEFAULT '',
                short_meaning TEXT NOT NULL,
                full_meaning TEXT NOT NULL,
                english_def TEXT NOT NULL DEFAULT '',
                example_en TEXT NOT NULL DEFAULT '',
                example_zh TEXT NOT NULL DEFAULT '',
                synonyms TEXT NOT NULL DEFAULT '',
                word_forms TEXT NOT NULL DEFAULT '',
                tags TEXT NOT NULL DEFAULT '',
                language TEXT NOT NULL DEFAULT 'en',
                FOREIGN KEY(deck_id) REFERENCES decks(id)
            );

            CREATE INDEX idx_words_deck_rank ON words(deck_id, rank_in_deck);
            CREATE INDEX idx_words_word_lower ON words(LOWER(word));
        """)

        decks_meta = [
            ("a1", "A1 基礎核心", "國中入門・日常高頻打底詞彙", "A1", "en", "leaf.fill", "#2E8B57", 1),
            ("a2", "A2 學測與日常必備", "高中學測・生活實用高頻字", "A2", "en", "sun.max.fill", "#D97706", 2),
            ("b1", "B1 牛津核心 Oxford 3000", "流暢閱讀與職場溝通核心字彙", "B1", "en", "book.fill", "#2563EB", 3),
            ("b2", "B2 多益與商務進階", "TOEIC 商務・新聞與大學進階字", "B2", "en", "briefcase.fill", "#7C3AED", 4),
            ("c1", "C1 托福與雅思核心", "TOEFL / IELTS 留學學術高頻詞", "C1", "en", "graduationcap.fill", "#DB2777", 5),
            ("c2", "C2 GRE 高階精選", "GRE 學術評論與高階文學詞彙", "C2", "en", "sparkles", "#0F766E", 6),
            ("jp", "JLPT 日文精選", "N5–N2 實用日文・正確平假名與羅馬拼音", "JLPT", "ja", "character.ja", "#E11D48", 7),
        ]
        dcur.executemany(
            "INSERT INTO decks (id, name, subtitle, cefr, language, icon, accent_hex, sort_order) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            decks_meta,
        )

        # Pull raw English words by GazeLex deck_id
        def fetch_clean_en(deck_ids):
            placeholders = ",".join("?" for _ in deck_ids)
            rows = scur.execute(
                f"SELECT word, phonetic, meaning, example, tags FROM vocab_cards WHERE deck_id IN ({placeholders}) ORDER BY id ASC",
                deck_ids,
            ).fetchall()
            out = []
            for word, phonetic, meaning, example, tags in rows:
                w = word.strip()
                if not re.match(r"^[A-Za-z][A-Za-z-]{1,24}$", w):
                    continue
                if w.isupper() and len(w) <= 5:
                    continue
                ipa = normalize_ipa(phonetic)
                if not ipa:
                    continue
                pos, short_m, full_m = clean_meaning(meaning)
                if not short_m:
                    continue
                eng_def, word_forms = parse_example_field(example)
                out.append((w, ipa, pos, short_m, full_m, eng_def, word_forms, tags.strip()))
            return out

        d2 = fetch_clean_en([2])
        d3 = fetch_clean_en([3])
        d4 = fetch_clean_en([4])
        d5 = fetch_clean_en([5])
        d6 = fetch_clean_en([6])
        d7 = fetch_clean_en([7])

        # Reorder A1 so substantive words appear before tiny grammar stopwords
        d2_substantive = [r for r in d2 if r[0].lower() not in FUNCTION_WORDS and len(r[0]) >= 3]
        d2_func = [r for r in d2 if r[0].lower() in FUNCTION_WORDS or len(r[0]) < 3]
        a1_rows = d2_substantive + d2_func

        # Split Deck 3 cleanly into A2 and B1
        half_d3 = len(d3) // 2
        a2_rows = d3[:half_d3]
        b1_rows = d3[half_d3:]
        b2_rows = d4 + d5
        c1_rows = d6
        c2_rows = d7

        # Add extra curated gem words at the top of C1/C2 if not already present
        existing_lower = {
            r[0].lower()
            for bucket in (a1_rows, a2_rows, b1_rows, b2_rows, c1_rows, c2_rows)
            for r in bucket
        }
        curated_extras = [
            ("c2", "serendipity", "/ˌserənˈdɪpəti/", "n.", "意外發現珍奇事物的運氣；機緣巧合", "n. 意外發現珍奇事物的運氣；機緣巧合", "the occurrence of finding valuable or agreeable things not sought for", "", "GRE ・ 高頻精選"),
            ("c1", "resilient", "/rɪˈzɪliənt/", "adj.", "有韌性的；能迅速復原的", "adj. 有彈性的；能迅速恢復活力的；有韌性的", "able to withstand or recover quickly from difficult conditions", "", "TOEFL ・ IELTS"),
            ("c2", "ephemeral", "/ɪˈfemərəl/", "adj.", "短暫的；轉瞬即逝的", "adj. 短暫的；朝生暮死的；轉瞬即逝的", "lasting for a very short time", "", "GRE ・ 高階文學"),
            ("c1", "ubiquitous", "/juːˈbɪkwɪtəs/", "adj.", "無處不在的；隨處可見的", "adj. 普遍存在的；無所不在的", "present, appearing, or found everywhere", "", "TOEFL ・ GRE"),
            ("c1", "pragmatic", "/præɡˈmætɪk/", "adj.", "務實的；講求實效的", "adj. 務實的；實用主義的", "dealing with things sensibly and realistically", "", "TOEFL ・ IELTS"),
            ("c2", "eloquent", "/ˈeləkwənt/", "adj.", "雄辯的；有說服力的；動人的", "adj. 雄辯的；口才流利的；富有表現力的", "fluent or persuasive in speaking or writing", "", "GRE ・ IELTS"),
            ("c1", "meticulous", "/məˈtɪkjələs/", "adj.", "一絲不苟的；極為細心的", "adj. 一絲不苟的；小心翼翼的；極為細緻的", "showing great attention to detail; very careful and precise", "", "TOEFL ・ GRE"),
            ("c2", "wanderlust", "/ˈwɒndəlʌst/", "n.", "漫遊癖；強烈的旅行渴望", "n. 強烈的旅行渴望；漫遊癖", "a strong desire to travel and explore the world", "", "高階文化詞彙"),
            ("c2", "quintessential", "/ˌkwɪntɪˈsenʃl/", "adj.", "最典型的；最具代表性的", "adj. 精髓的；最典型的；最具代表性的", "representing the most perfect or typical example of a quality or class", "", "GRE ・ 進階閱讀"),
            ("c1", "catalyst", "/ˈkætəlɪst/", "n.", "催化劑；促成變革的人事物", "n. 催化劑；促使重大改變的因素", "a person or thing that precipitates an event or change", "", "TOEFL ・ IELTS"),
        ]

        # Promote curated example words toward the front of their respective decks so widgets feel immediately impressive
        deck_buckets = {
            "a1": a1_rows,
            "a2": a2_rows,
            "b1": b1_rows,
            "b2": b2_rows,
            "c1": c1_rows,
            "c2": c2_rows,
        }

        for deck_id, w, ipa, pos, sm, fm, edef, forms, tags in curated_extras:
            if w.lower() not in existing_lower:
                deck_buckets[deck_id].insert(0, (w, ipa, pos, sm, fm, edef, forms, tags))
                existing_lower.add(w.lower())

        seen_global = set()
        for deck_id, rows in deck_buckets.items():
            # Put words with curated example sentences near the top, keeping the rest in frequency order
            prioritized = [r for r in rows if r[0].lower() in CURATED_EXAMPLES]
            rest = [r for r in rows if r[0].lower() not in CURATED_EXAMPLES]
            ordered = prioritized + rest

            rank = 0
            batch = []
            for w, ipa, pos, short_m, full_m, eng_def, word_forms, tags in ordered:
                wl = w.lower()
                if wl in seen_global:
                    continue
                seen_global.add(wl)
                rank += 1
                ex_en, ex_zh, syn = CURATED_EXAMPLES.get(wl, ("", "", ""))
                if wl in CURATED_OVERRIDES:
                    ipa, pos, short_m, full_m = CURATED_OVERRIDES[wl]
                batch.append((
                    deck_id, rank, w, ipa, "", pos, short_m, full_m,
                    eng_def, ex_en, ex_zh, syn, word_forms, tags, "en"
                ))
            dcur.executemany("""
                INSERT INTO words (
                    deck_id, rank_in_deck, word, phonetic, romaji, pos,
                    short_meaning, full_meaning, english_def, example_en, example_zh,
                    synonyms, word_forms, tags, language
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, batch)
            dcur.execute("UPDATE decks SET word_count = ? WHERE id = ?", (len(batch), deck_id))

        # Insert curated JLPT Japanese words (deduplicated)
        jp_seen = set()
        jp_batch = []
        jp_rank = 0
        for w, kana, romaji, pos, meaning_zh, ex_jp, ex_zh, lvl in JLPT_WORDS:
            if w in jp_seen:
                continue
            jp_seen.add(w)
            jp_rank += 1
            jp_batch.append((
                "jp", jp_rank, w, kana, romaji, pos, meaning_zh, f"{pos} {meaning_zh}",
                "", ex_jp, ex_zh, "", "", lvl, "ja"
            ))
        dcur.executemany("""
            INSERT INTO words (
                deck_id, rank_in_deck, word, phonetic, romaji, pos,
                short_meaning, full_meaning, english_def, example_en, example_zh,
                synonyms, word_forms, tags, language
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, jp_batch)
        dcur.execute("UPDATE decks SET word_count = ? WHERE id = ?", (len(jp_batch), "jp"))

        dst.commit()
        dcur.execute("VACUUM")
        dst.commit()

        # Report stats
        print(f"Built {OUT_DB} ({OUT_DB.stat().st_size / (1024*1024):.2f} MB)")
        for row in dcur.execute("SELECT id, name, word_count FROM decks ORDER BY sort_order"):
            print(f"  {row[0]:4s} | {row[1]}: {row[2]} words")
        total = dcur.execute("SELECT COUNT(*) FROM words").fetchone()[0]
        print(f"Total words: {total}")

        dst.close()
        src.close()
    finally:
        if os.path.exists(src_path):
            os.unlink(src_path)


if __name__ == "__main__":
    main()
