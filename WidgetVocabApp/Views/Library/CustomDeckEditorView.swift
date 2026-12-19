import SwiftUI

struct CreateCustomDeckSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var subtitle = ""
    @State private var language = "en"
    @State private var selectedHex = "#2563EB"

    private let colorChoices = ["#2563EB", "#B45309", "#0F766E", "#7C3AED", "#DB2777", "#DC2626"]

    var body: some View {
        NavigationStack {
            Form {
                Section("卡組資訊") {
                    TextField("卡組名稱（例如：科技英文 / 京都旅遊）", text: $name)
                    TextField("簡短說明（選填）", text: $subtitle)
                    Picker("語言", selection: $language) {
                        Text("英文").tag("en")
                        Text("日文").tag("ja")
                    }
                }

                Section("主題色") {
                    HStack(spacing: 14) {
                        ForEach(colorChoices, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedHex == hex ? 3 : 0)
                                        .padding(-3)
                                )
                                .onTapGesture { selectedHex = hex }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle("建立自訂卡組")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("建立") {
                        appState.createCustomDeck(
                            name: name,
                            subtitle: subtitle,
                            language: language,
                            accentHex: selectedHex
                        )
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct AddCustomWordSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let deckId: String

    @State private var word = ""
    @State private var phonetic = ""
    @State private var meaning = ""
    @State private var example = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("單字內容") {
                    TextField("單字（必填，例如：resilient）", text: $word)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("音標或假名（選填，例如：/rɪˈzɪliənt/）", text: $phonetic)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("中文釋義（必填，例如：有韌性的）", text: $meaning)
                    TextField("例句（選填）", text: $example, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("新增單字")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("加入") {
                        appState.addWord(
                            toCustomDeck: deckId,
                            word: word,
                            phonetic: phonetic,
                            meaning: meaning,
                            example: example
                        )
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(
                        word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }
}

struct BulkImportSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    let deckId: String

    @State private var rawText = """
    serendipity, 意外的美好發現, /ˌserənˈdɪpəti/, Finding that café was pure serendipity.
    pragmatic, 務實的；講求實效的, /præɡˈmætɪk/, We need a pragmatic approach.
    """
    @State private var importedMessage: String? = nil

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("每行一筆，支援逗號或 Tab 分隔：\n單字, 中文釋義, 音標(選填), 例句(選填)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                TextEditor(text: $rawText)
                    .font(.system(.footnote, design: .monospaced))
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)

                if let importedMessage {
                    Text(importedMessage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal)
                }

                Spacer()
            }
            .padding(.top, 12)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("批次匯入單字")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("關閉") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("匯入") {
                        let count = appState.bulkImportWords(intoCustomDeck: deckId, rawText: rawText)
                        importedMessage = "已成功匯入 \(count) 筆單字！"
                        if count > 0 {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                dismiss()
                            }
                        }
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
