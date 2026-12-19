import SwiftUI
import UIKit

/// Beginner-friendly iPhone setup screen for free Google Gemini API (no credit card),
/// OpenRouter free tier, Groq free tier, or OpenAI.
struct AISettingsView: View {
    @ObservedObject private var tutor = AITutorService.shared
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProvider: AIProvider = .gemini
    @State private var apiKeyInput: String = ""
    @State private var modelInput: String = ""
    @State private var showRawKey = false
    @State private var isTesting = false
    @State private var testStatusMessage: String? = nil
    @State private var testSucceeded = false

    var body: some View {
        Form {
            // Current status banner
            Section {
                HStack(spacing: 12) {
                    Image(systemName: tutor.isConfigured ? "checkmark.seal.fill" : "sparkles")
                        .font(.title2)
                        .foregroundStyle(tutor.isConfigured ? .green : Color(hex: "#B45309"))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tutor.isConfigured ? "AI 助教已連線（\(tutor.provider.shortBadge)）" : "設定免費 AI 助教（NT$0・免綁卡）")
                            .font(.subheadline.weight(.bold))
                        Text(
                            tutor.isConfigured
                                ? "目前使用模型：\(tutor.modelName)，金鑰安全加密存於本機 Keychain。"
                                : "推薦使用 Google Gemini 免費額度，個人每天練對話與問文法幾乎完全免費。"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            // Provider & API Key inputs
            Section("1. 選擇免費 AI 服務與填入 API Key") {
                Picker("AI 服務商", selection: $selectedProvider) {
                    ForEach(AIProvider.allCases) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .onChange(of: selectedProvider) { _, newProvider in
                    tutor.switchProvider(newProvider)
                    apiKeyInput = tutor.apiKey
                    modelInput = tutor.modelName
                    testStatusMessage = nil
                }

                HStack(spacing: 8) {
                    if showRawKey {
                        TextField("貼上 API Key（\(selectedProvider.keyPlaceholder)）", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.footnote.monospaced())
                    } else {
                        SecureField("貼上 API Key（\(selectedProvider.keyPlaceholder)）", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.footnote.monospaced())
                    }

                    Button {
                        showRawKey.toggle()
                    } label: {
                        Image(systemName: showRawKey ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    Button {
                        if let clip = UIPasteboard.general.string {
                            apiKeyInput = clip.trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    } label: {
                        Label("一鍵貼上剪貼簿", systemImage: "doc.on.clipboard")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    if !apiKeyInput.isEmpty {
                        Button("清除", role: .destructive) {
                            apiKeyInput = ""
                            tutor.clearCurrentKey()
                            testStatusMessage = nil
                        }
                        .font(.caption.weight(.semibold))
                    }
                }

                // Model selector
                Menu {
                    ForEach(selectedProvider.suggestedModels, id: \.self) { m in
                        Button(m) { modelInput = m }
                    }
                } label: {
                    HStack {
                        Text("模型名稱")
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(modelInput.isEmpty ? selectedProvider.defaultModel : modelInput)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // Save & Test button
            Section {
                Button {
                    saveAndTest()
                } label: {
                    HStack {
                        Spacer()
                        if isTesting {
                            ProgressView()
                                .padding(.trailing, 6)
                            Text("連線測試中…")
                        } else {
                            Label("儲存並測試連線", systemImage: "bolt.fill")
                                .fontWeight(.bold)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .disabled(isTesting || apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let msg = testStatusMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: testSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(testSucceeded ? .green : .red)
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(testSucceeded ? Color.primary : Color.red)
                    }
                    .padding(.vertical, 2)
                }
            }

            // 30-second Free Key Guide
            Section("2. 30 秒免費取得 API Key 教學（免綁信用卡）") {
                VStack(alignment: .leading, spacing: 10) {
                    if selectedProvider == .gemini {
                        stepRow("1", "點下方按鈕前往 Google AI Studio，用你的 Google 帳號登入。")
                        stepRow("2", "點畫面上的「Get API key」→「Create API key」（完全不用輸入信用卡）。")
                        stepRow("3", "複製開頭為 AIzaSy... 的金鑰，回到這裡按「一鍵貼上剪貼簿」再點「儲存並測試連線」即可！")
                        Text("備註：若某個免費模型剛好遇到尖峰限速，App 會自動切換到備援的免費 Gemini Flash 模型。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if selectedProvider == .openrouter {
                        stepRow("1", "前往 OpenRouter 免費註冊帳號（免綁卡）。")
                        stepRow("2", "建立一組 sk-or-v1-... API Key 並貼上。")
                        stepRow("3", "使用預設模型 openrouter/free 即可自動路由免費模型。")
                    } else if selectedProvider == .groq {
                        stepRow("1", "前往 Groq Console 用 Google / GitHub 免費登入（免綁卡）。")
                        stepRow("2", "建立 gsk_... API Key 貼回這裡即可享受超快回覆。")
                    } else {
                        stepRow("1", "前往 OpenAI Platform 儲值 US$5 後建立 API Key。")
                        stepRow("2", "搭配 gpt-4o-mini 個人每天練 50 句每月僅約台幣 15 元。")
                    }

                    Button {
                        openURL(selectedProvider.keySignupURL)
                    } label: {
                        Label("前往取得 \(selectedProvider.shortBadge) API Key", systemImage: "safari.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color(hex: "#B45309").opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(Color(hex: "#B45309"))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(.vertical, 4)
            }

            Section("隱私與安全說明") {
                Text("你的 API Key 只會加密儲存在你這支 iPhone 本機的 iOS Keychain 裡，由你的手機直接連線至所選的 AI 服務商，不經過任何第三方中繼伺服器。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("免費 AI 助教設定")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedProvider = tutor.provider
            apiKeyInput = tutor.apiKey
            modelInput = tutor.modelName
        }
    }

    private func stepRow(_ num: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(num)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color(hex: "#B45309"), in: Circle())
            Text(text)
                .font(.caption)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func saveAndTest() {
        tutor.saveConfiguration(provider: selectedProvider, apiKey: apiKeyInput, modelName: modelInput)
        isTesting = true
        testStatusMessage = nil

        Task {
            do {
                let greeting = try await tutor.testConnection()
                testSucceeded = true
                testStatusMessage = "連線成功（\(tutor.modelName)）：\(greeting)"
            } catch {
                testSucceeded = false
                testStatusMessage = error.localizedDescription
            }
            isTesting = false
        }
    }
}
