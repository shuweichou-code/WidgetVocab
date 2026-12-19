# 詞瞥 WidgetVocab — iPhone 鎖定畫面＆主畫面單字小工具 App

專為 iPhone（iOS 17+）打造的**原生 SwiftUI + WidgetKit** 單字學習 App，靈感來自《Widget Vocabulary: Learn Words》，**100% 免費、零廣告、零追蹤、完全離線可用**，並針對原 App 使用者評論痛點特別優化。

## 特色功能

- **鎖定畫面＆主畫面小工具（WidgetKit + iOS 17 互動按鈕）**
  - 鎖定畫面支援 **矩形（單字＋音標＋釋義）**、**單行**、**圓形** 三種格式。
  - **多顆不重複**：同時在鎖定畫面放兩顆小工具時，只要把第二顆的「小工具編號」改成 `第 2 顆`，就會永遠顯示不同單字。
  - **正常英文大小寫**：預設原始大小寫，也可自行切換首字大寫或全大寫（不再強制全大寫）。
  - 主畫面支援 **小 / 中 / 大** 三種尺寸與 **5 款配色主題**（暖紙白、極夜黑、森林綠、深海藍、焦糖咖），並內建 **「已學會」**、**「下一個字」** 互動按鈕，不用打開 App 就能直接刷字。
  - 點擊任何小工具會透過 Deep Link 直接開啟該單字的詳細字卡並朗讀發音。
- **內建 14,756 筆完全離線單字庫（繁體中文釋義＋標準 IPA 音標）**
  - `A1 基礎核心`（1,588 字）
  - `A2 學測與日常必備`（1,463 字）
  - `B1 牛津核心 Oxford 3000`（1,463 字）
  - `B2 多益與商務進階`（3,100 字）
  - `C1 托福與雅思核心 TOEFL / IELTS`（3,617 字）
  - `C2 GRE 高階精選`（3,424 字）
  - `JLPT 日文精選`（101 字，附正確平假名讀音、羅馬拼音與日文例句）
- **SM-2 間隔重複字卡**：搭配離線美式／英式／澳式／日文發音與慢速朗讀。
- **互動測驗**：看字選義、看義選字、聽音拼字，答錯自動排回今日複習。
- **5 秒開口發音練習**：螢幕出字後 5 秒內唸出，使用 iOS 語音辨識即時檢核並累積連勝紀錄。
- **無限自訂單字卡組**：支援逐筆新增、CSV / 文字批次匯入與 CSV 匯出備份。

---

## 在 Mac 上用 Xcode 安裝到你的 iPhone（約 3 分鐘）

### 1. 取得專案並用 Xcode 開啟
```bash
git clone https://github.com/shuweichou-code/WidgetVocab.git
cd WidgetVocab
open WidgetVocab.xcodeproj
```

### 2. 設定簽署（免費 Apple ID 即可！）
1. 用 USB 線連接你的 iPhone 與 Mac，並在 iPhone 上點「信任此電腦」。
2. 在 Xcode 左側點最上方的藍色專案圖示 **`WidgetVocab`**。
3. 依序選擇兩個 Target：**`WidgetVocab`** 與 **`WidgetVocabWidgets`**，進入 **Signing & Capabilities** 分頁：
   - 勾選 **Automatically manage signing**
   - 在 **Team** 下拉選單選擇你的 Apple ID（若還沒登入，點 `Add Account...` 登入）
   - 若 Xcode 提示 Bundle Identifier 已被使用，可執行下方指令一鍵更換前綴（或在兩個 Target 手動修改，保持小工具為 `<主App ID>.widgets`）：
     ```bash
     ./scripts/configure_signing.sh com.你的名字.widgetvocab
     ```
4. 在 Xcode 上方裝置列表選擇你的 **iPhone**，按下 **Run（⌘R）** 即可安裝！
5. 首次安裝後，在 iPhone 前往 **「設定 → 一般 → VPN 與裝置管理」** 信任你的開發者憑證即可打開 App。

> **小提醒（免費 Apple ID vs 付費開發者帳號）**：
> - 本專案預設**不強制綁定 App Groups 權限**，因此用**免費 Apple ID** 就能一次編譯成功，所有鎖定畫面與主畫面小工具（A1–C2 / JLPT / 多顆不重複 / 互動換字 / 點擊跳轉發音）全部立即可用！
> - 若你有付費 Apple Developer 帳號，可在兩個 Target 的 *Signing & Capabilities* 中按 `+ Capability` → 加入 **App Groups** 並勾選 `group.com.shuweichou.widgetvocab`（需與 `Shared/AppConfig.swift` 一致），即可讓自訂卡組與主畫面小工具即時跨程序同步。

### 3. 在 iPhone 加入鎖定畫面＆主畫面小工具
- **鎖定畫面**：長按鎖定畫面 →「自訂」→ 選「鎖定畫面」→ 點時鐘下方區塊 → 搜尋「**詞瞥**」加入；點已加入的小工具可選擇單字庫（A1–C2 / JLPT）與「小工具編號（第 1 顆 / 第 2 顆）」。
- **主畫面**：長按主畫面空白處 → 左上角「編輯 → 加入小工具」→ 搜尋「**詞瞥**」→ 選小／中／大尺寸；加入後長按小工具點「編輯小工具」即可切換配色主題與更新頻率。
