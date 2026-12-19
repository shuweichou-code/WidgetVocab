import SwiftUI

/// Epop-style Mistake Notebook (錯題筆記本) collecting mistakes across Context Cloze,
/// Grammar Builder, Listening, and Quizzes with detailed Chinese explanations.
struct MistakeNotebookView: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared

    @State private var selectedCategory: MistakeCategory? = nil
    @State private var showResolved = false
    @State private var aiMistakeTarget: MistakeRecord? = nil

    private var filteredMistakes: [MistakeRecord] {
        appState.mistakes.filter { item in
            let matchesStatus = showResolved ? item.isResolved : !item.isResolved
            let matchesCat = (selectedCategory == nil) || (item.category == selectedCategory)
            return matchesStatus && matchesCat
        }
        .sorted { $0.lastMissedAt > $1.lastMissedAt }
    }

    var body: some View {
        List {
            Section {
                Picker("狀態", selection: $showResolved) {
                    Text("待複習（\(appState.unresolvedMistakes.count)）").tag(false)
                    Text("已搞懂").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(title: "全部", isSelected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(MistakeCategory.allCases) { cat in
                            filterChip(title: cat.label, isSelected: selectedCategory == cat) {
                                selectedCategory = cat
                            }
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }

            if filteredMistakes.isEmpty {
                Section {
                    VStack(spacing: 10) {
                        Image(systemName: showResolved ? "books.vertical" : "checkmark.seal.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.green)
                        Text(showResolved ? "尚未有已解決的錯題紀錄" : "目前沒有待複習的錯題，太棒了！")
                            .font(.subheadline.weight(.semibold))
                        Text("在「語境填空」、「文法排排看」或「聽力訓練」答錯的題目會自動收集在這裡並附上完整解析。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }
            } else {
                Section("共 \(filteredMistakes.count) 筆錯題解析") {
                    ForEach(filteredMistakes) { item in
                        mistakeCard(item)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    appState.deleteMistake(id: item.id)
                                } label: {
                                    Label("刪除", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .navigationTitle("錯題筆記本")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $aiMistakeTarget) { item in
            AskAITutorSheet(
                title: "錯題解析：\(item.correctAnswer)",
                contextPrompt: "題型：\(item.category.label)\n題目：\(item.prompt)\n中文提示：\(item.promptZh)\n正確答案：\(item.correctAnswer)\n我上次答錯寫成：\(item.lastWrongAnswer)\n原始解析：\(item.explanationZh)",
                quickQuestions: [
                    "為什麼我原本寫的答案不對？差在哪裡？",
                    "請給我一個秒懂這條規則的記憶口訣",
                    "再出 2 題類似的練習題考考我（先不要給我答案）"
                ]
            )
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    isSelected ? Color(hex: "#B45309") : Color(uiColor: .secondarySystemGroupedBackground),
                    in: Capsule()
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    private func mistakeCard(_ item: MistakeRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(item.category.label, systemImage: item.category.icon)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(hex: item.category.tintHex))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: item.category.tintHex).opacity(0.14), in: Capsule())

                Text("錯 \(item.mistakeCount) 次")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.red)

                Spacer()

                Button {
                    speech.speak(item.correctAnswer, language: "en")
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.subheadline)
                        .foregroundStyle(Color(hex: item.category.tintHex))
                }
                .buttonStyle(.plain)
            }

            Text(item.prompt)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            if !item.promptZh.isEmpty {
                Text(item.promptZh)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 6) {
                    Text("正解")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.green)
                    Text(item.correctAnswer)
                        .font(.caption.weight(.semibold))
                }
                if !item.lastWrongAnswer.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Text("上次作答")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.red)
                        Text(item.lastWrongAnswer)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(item.explanationZh)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button {
                    aiMistakeTarget = item
                } label: {
                    Label("問 AI 深入解析", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(hex: "#2563EB").opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(Color(hex: "#2563EB"))
                }
                .buttonStyle(.plain)

                if !item.isResolved {
                    Button {
                        withAnimation {
                            appState.resolveMistake(id: item.id)
                        }
                    } label: {
                        Label("已搞懂 (+15 XP)", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.green.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
