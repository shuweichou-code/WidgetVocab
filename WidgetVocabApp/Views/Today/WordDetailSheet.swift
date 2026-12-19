import SwiftUI

/// Rich detail card shown when tapping any word in the Library OR deep-linking from a Lock Screen / Home Screen widget.
struct WordDetailSheet: View {
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var speech = SpeechService.shared
    @Environment(\.dismiss) private var dismiss

    let word: VocabWord
    @State private var showAITutor = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Hero header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            if !word.pos.isEmpty {
                                Text(word.pos)
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(Color(hex: "#B45309").opacity(0.14), in: Capsule())
                                    .foregroundStyle(Color(hex: "#B45309"))
                            }
                            ForEach(word.tagList.prefix(3), id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.primary.opacity(0.06), in: Capsule())
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }

                        Text(word.word)
                            .font(.system(size: 38, weight: .bold, design: .serif))
                            .textSelection(.enabled)

                        if !word.displayPhonetic.isEmpty {
                            Text(word.displayPhonetic)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 10) {
                            Button {
                                speech.speak(word.word, language: word.language, slow: false)
                            } label: {
                                Label("標準發音", systemImage: "speaker.wave.2.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Color(hex: "#B45309"), in: Capsule())
                                    .foregroundStyle(.white)
                            }

                            Button {
                                speech.speak(word.word, language: word.language, slow: true)
                            } label: {
                                Label("慢速朗讀", systemImage: "tortoise.fill")
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(Color.primary.opacity(0.08), in: Capsule())
                                    .foregroundStyle(.primary)
                            }
                        }
                        .padding(.top, 4)
                    }

                    Divider()

                    // Traditional Chinese meaning
                    sectionCard(title: "中文釋義") {
                        Text(word.fullMeaning)
                            .font(.title3.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    // Example sentence
                    if !word.exampleEn.isEmpty {
                        sectionCard(title: "實用例句") {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    Text(word.exampleEn)
                                        .font(.body)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                    Button {
                                        speech.speak(word.exampleEn, language: word.language)
                                    } label: {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .foregroundStyle(Color(hex: "#B45309"))
                                    }
                                }
                                if !word.exampleZh.isEmpty {
                                    Text(word.exampleZh)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    // English definition
                    if !word.englishDef.isEmpty {
                        sectionCard(title: "英英釋義") {
                            Text(word.englishDef)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // Synonyms
                    if !word.synonymList.isEmpty {
                        sectionCard(title: "相關詞彙 / 同義詞") {
                            HStack(spacing: 8) {
                                ForEach(word.synonymList, id: \.self) { syn in
                                    Text(syn)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color(hex: "#B45309").opacity(0.1), in: Capsule())
                                }
                            }
                        }
                    }

                    // Word forms
                    if !word.wordForms.isEmpty {
                        sectionCard(title: "詞形變化") {
                            Text(word.wordForms)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    // Quick status actions
                    HStack(spacing: 12) {
                        Button {
                            appState.toggleBookmark(for: word)
                        } label: {
                            Label(
                                appState.isBookmarked(word.id) ? "已收藏" : "加入收藏",
                                systemImage: appState.isBookmarked(word.id) ? "bookmark.fill" : "bookmark"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(hex: "#B45309").opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(Color(hex: "#B45309"))
                        }

                        Button {
                            appState.toggleMastered(for: word)
                        } label: {
                            Label(
                                appState.isMastered(word.id) ? "已標記學會" : "標記已學會",
                                systemImage: appState.isMastered(word.id) ? "checkmark.circle.fill" : "checkmark.circle"
                            )
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.green)
                        }
                    }

                    Button {
                        showAITutor = true
                    } label: {
                        Label("問 AI 助教（近義字比較・道地例句・記憶法）", systemImage: "sparkles")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(LinearGradient(colors: [Color(hex: "#2563EB"), Color(hex: "#7C3AED")], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("單字詳情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onAppear {
                speech.speak(word.word, language: word.language)
            }
            .sheet(isPresented: $showAITutor) {
                AskAITutorSheet(
                    title: "\(word.word) \(word.shortPhonetic)",
                    contextPrompt: "單字：\(word.word)\n音標：\(word.displayPhonetic)\n詞性：\(word.pos)\n中文釋義：\(word.fullMeaning)\n例句：\(word.exampleEn)",
                    quickQuestions: [
                        "這個字跟常見的近義字有什麼語感差別？",
                        "請用「\(word.word)」造 3 個日常口語與職場例句（附中文翻譯）",
                        "有什麼好記的字根字首或聯想記憶法？",
                        "使用「\(word.word)」時台灣人最容易犯什麼文法或搭配詞錯誤？"
                    ]
                )
            }
        }
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
