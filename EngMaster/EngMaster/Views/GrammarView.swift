import SwiftUI

// MARK: - 文法学習画面
struct GrammarView: View {
    @State private var selectedTopicId: String?
    @State private var aiExplanation: GrammarExplanation?
    @State private var isLoading = false
    @State private var aiError: String?
    @State private var cachedTopics: [String: Bool] = [:]

    let grammarTopics: [GrammarTopic] = [
        GrammarTopic(id: "1", title: "时态基础", subtitle: "现在时、过去时、将来时", icon: "clock.fill", color: .blue),
        GrammarTopic(id: "2", title: "虚拟语气", subtitle: "If 条件句、愿望表达", icon: "cloud.fill", color: .purple),
        GrammarTopic(id: "3", title: "被动语态", subtitle: "be + 过去分词", icon: "arrow.2.squarepath", color: .green),
        GrammarTopic(id: "4", title: "定语从句", subtitle: "who, which, that 引导", icon: "link", color: .orange),
        GrammarTopic(id: "5", title: "状语从句", subtitle: "时间、原因、条件", icon: "text.quote", color: .pink),
        GrammarTopic(id: "6", title: "比较级和最高级", subtitle: "-er, -est, more, most", icon: "chart.bar.fill", color: .yellow),
        GrammarTopic(id: "7", title: "不定式和动名词", subtitle: "to do vs doing", icon: "arrow.triangle.2.circlepath", color: .indigo),
        GrammarTopic(id: "8", title: "介词用法", subtitle: "in, on, at, by 等", icon: "location.fill", color: .teal)
    ]

    var selectedTopic: GrammarTopic? {
        grammarTopics.first { $0.id == selectedTopicId }
    }

    var body: some View {
        HStack(spacing: 0) {
            // 左侧列表
            VStack(spacing: 0) {
                Text("📚 语法")
                    .font(.system(size: 22, weight: .bold))
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.windowBackgroundColor).opacity(0.5))

                Divider()

                ScrollView(showsIndicators: true) {
                    VStack(spacing: 2) {
                        ForEach(grammarTopics) { topic in
                            let isSelected = selectedTopicId == topic.id
                            let isCached = cachedTopics[topic.id] == true

                            Button(action: { selectTopic(topic) }) {
                                HStack(spacing: 12) {
                                    Image(systemName: topic.icon)
                                        .font(.system(size: 20))
                                        .foregroundColor(topic.color)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(topic.title)
                                            .font(.system(size: 16, weight: isSelected ? .bold : .regular))
                                            .foregroundColor(isSelected ? .blue : .primary)
                                        Text(topic.subtitle)
                                            .font(.system(size: 12))
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    if isCached {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(.green)
                                    }

                                    if isSelected {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 14))
                                            .foregroundColor(.blue)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            .frame(width: 260)
            .background(Color(.windowBackgroundColor).opacity(0.3))

            Divider()

            // 右侧讲解
            VStack(spacing: 0) {
                if let topic = selectedTopic {
                    // 顶部标题
                    HStack {
                        Text("✨ \(topic.title)")
                            .font(.system(size: 22, weight: .bold))
                        Spacer()
                        if isLoading {
                            ProgressView()
                        }
                    }
                    .padding(16)
                    .background(Color(.windowBackgroundColor).opacity(0.5))

                    Divider()

                    // 讲解内容
                    ScrollView(showsIndicators: true) {
                        if let explanation = aiExplanation {
                            grammarExplanationContent(explanation)
                                .padding(16)
                        } else if let error = aiError {
                            VStack(spacing: 12) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.orange)
                                Text(error)
                                    .foregroundColor(.red)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, minHeight: 200)
                        } else {
                            ProgressView("AI 正在生成讲解...")
                                .frame(maxWidth: .infinity, minHeight: 200)
                        }
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "text.book.closed.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.4))
                        Text("选择一个语法主题")
                            .font(.system(size: 20))
                            .foregroundColor(.secondary)
                        Text("AI 会自动生成讲解\n包含规则、例句、常见错误和练习建议")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .onAppear { loadCachedStatus() }
    }

    private func selectTopic(_ topic: GrammarTopic) {
        selectedTopicId = topic.id
        aiError = nil

        // 检查缓存
        if let cached = GrammarCacheService.shared.getCachedExplanation(topicId: topic.id) {
            aiExplanation = cached
            cachedTopics[topic.id] = true
        } else {
            aiExplanation = nil
            Task { await loadGrammarExplanation(topic: topic) }
        }
    }

    private func loadCachedStatus() {
        for topic in grammarTopics {
            cachedTopics[topic.id] = GrammarCacheService.shared.hasCachedExplanation(topicId: topic.id)
        }
        // 自动选择第一个未缓存的主题
        if let firstUncached = grammarTopics.first(where: { !(cachedTopics[$0.id] ?? false) }) {
            selectTopic(firstUncached)
        } else if let first = grammarTopics.first {
            selectTopic(first)
        }
    }

    private func grammarExplanationContent(_ explanation: GrammarExplanation) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("📖 详细讲解")
                    .font(.system(size: 18, weight: .bold))
                Text(explanation.explanation)
                    .foregroundColor(.secondary)
                    .lineSpacing(6)
                    .font(.system(size: 16))
            }

            if !explanation.rules.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("📝 语法规则")
                        .font(.system(size: 18, weight: .bold))
                    ForEach(explanation.rules.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i + 1).")
                                .foregroundColor(.blue)
                                .fontWeight(.bold)
                                .font(.system(size: 16))
                            Text(explanation.rules[i])
                                .font(.system(size: 16))
                        }
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.05))
                .cornerRadius(12)
            }

            if !explanation.examples.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("💬 实用例句")
                        .font(.system(size: 18, weight: .bold))
                    ForEach(explanation.examples) { example in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("• \(example.english)")
                                .fontWeight(.medium)
                                .font(.system(size: 16))
                            Text("  \(example.chinese)")
                                .foregroundColor(.secondary)
                                .font(.system(size: 14))
                        }
                    }
                }
                .padding()
                .background(Color.green.opacity(0.05))
                .cornerRadius(12)
            }

            if !explanation.commonMistakes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("⚠️ 常见错误")
                        .font(.system(size: 18, weight: .bold))
                    ForEach(explanation.commonMistakes.indices, id: \.self) { i in
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(explanation.commonMistakes[i])
                                .font(.system(size: 16))
                        }
                    }
                }
                .padding()
                .background(Color.orange.opacity(0.05))
                .cornerRadius(12)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("💡 练习建议")
                    .font(.system(size: 18, weight: .bold))
                Text(explanation.practiceTip)
                    .foregroundColor(.green)
                    .font(.system(size: 16))
                    .lineSpacing(4)
            }
            .padding()
            .background(Color.green.opacity(0.05))
            .cornerRadius(12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func loadGrammarExplanation(topic: GrammarTopic) async {
        guard AIService.shared.isConfigured else {
            await MainActor.run {
                aiError = "⚠️ API Key 未配置，无法生成讲解。"
                isLoading = false
            }
            return
        }

        await MainActor.run { isLoading = true }

        do {
            let explanation = try await AIService.shared.generateGrammarExplanation(topic: topic.title)
            await MainActor.run {
                aiExplanation = explanation
                isLoading = false
                cachedTopics[topic.id] = true
            }
            // 保存到缓存
            GrammarCacheService.shared.saveExplanation(explanation, topicId: topic.id)
        } catch {
            await MainActor.run {
                aiError = "❌ AI 讲解生成失败: \(error.localizedDescription)"
                isLoading = false
            }
            print("❌ 语法讲解生成错误: \(error)")
        }
    }
}

struct GrammarTopic: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
}

#Preview { GrammarView() }
