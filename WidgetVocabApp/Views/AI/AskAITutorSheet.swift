import SwiftUI

/// Reusable Epop-style "Ask AI Tutor" Q&A sheet launched from any Word Card,
/// Grammar Builder puzzle, or Mistake Notebook entry.
struct AskAITutorSheet: View {
    @ObservedObject private var tutor = AITutorService.shared
    @Environment(\.dismiss) private var dismiss

    let title: String
    let contextPrompt: String
    let quickQuestions: [String]

    @State private var turns: [AIChatTurn] = []
    @State private var questionInput = ""
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var showAISettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !tutor.isConfigured {
                    Button {
                        showAISettings = true
                    } label: {
                        HStack {
                            Image(systemName: "key.fill")
                            Text("點此 30 秒設定免費 Gemini API Key 即可隨時發問")
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                        }
                        .padding(12)
                        .background(Color.orange.opacity(0.15))
                        .foregroundStyle(Color(hex: "#B45309"))
                    }
                    .buttonStyle(.plain)
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            // Context summary card
                            VStack(alignment: .leading, spacing: 4) {
                                Text("提問主題")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                Text(title)
                                    .font(.headline)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                            if turns.isEmpty {
                                Text("快速提問")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .padding(.top, 4)

                                ForEach(quickQuestions, id: \.self) { q in
                                    Button {
                                        ask(q)
                                    } label: {
                                        HStack {
                                            Text(q)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                            Image(systemName: "sparkles")
                                                .foregroundStyle(Color(hex: "#B45309"))
                                        }
                                        .padding(13)
                                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            ForEach(turns) { turn in
                                HStack {
                                    if turn.isUser { Spacer(minLength: 40) }
                                    Text(turn.text)
                                        .font(.subheadline)
                                        .textSelection(.enabled)
                                        .padding(13)
                                        .background(
                                            turn.isUser
                                                ? Color(hex: "#B45309")
                                                : Color(uiColor: .secondarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        )
                                        .foregroundStyle(turn.isUser ? Color.white : Color.primary)
                                    if !turn.isUser { Spacer(minLength: 20) }
                                }
                                .id(turn.id)
                            }

                            if isLoading {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Text("AI 助教整理回答中…")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(10)
                            }

                            if let err = errorMessage {
                                Text(err)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                    .padding(10)
                                    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: turns.count) { _, _ in
                        if let last = turns.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                // Bottom input bar
                VStack(spacing: 0) {
                    Divider()
                    HStack(spacing: 8) {
                        TextField("輸入任何單字或文法問題…", text: $questionInput, axis: .vertical)
                            .lineLimit(1...3)
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .onSubmit { ask(questionInput) }

                        Button {
                            ask(questionInput)
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(questionInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading ? Color.secondary.opacity(0.4) : Color(hex: "#B45309"))
                        }
                        .disabled(questionInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
                .background(Color(uiColor: .systemBackground))
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("問 AI 英文助教")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showAISettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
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
        }
    }

    private func ask(_ raw: String) {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !isLoading else { return }
        questionInput = ""
        errorMessage = nil

        let historySnapshot = turns
        turns.append(AIChatTurn(isUser: true, text: q))
        isLoading = true

        Task {
            do {
                let answer = try await tutor.askTutor(contextPrompt: contextPrompt, history: historySnapshot, question: q)
                turns.append(AIChatTurn(isUser: false, text: answer))
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}
