import SwiftUI
import AVFoundation

// MARK: - 查词画面
struct LookupView: View {
    @State private var query = ""
    @State private var lookupWord: Word?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var speechSynthesizer = AVSpeechSynthesizer()

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 18) {
                Text("🔎 查词")
                    .font(.system(size: 28, weight: .bold))

                searchSection

                if isLoading {
                    ProgressView("正在查询并加入学习列表...")
                        .frame(maxWidth: .infinity, minHeight: 180)
                } else if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.06))
                        .cornerRadius(10)
                } else if let lookupWord {
                    lookupResultSection(for: lookupWord)
                }
            }
            .padding(18)
        }
    }

    private var searchSection: some View {
        HStack(spacing: 10) {
            TextField("输入要查的英文单词", text: $query)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .font(.system(size: 18))
                .disableAutocorrection(true)
                .onSubmit { Task { await lookup() } }

            Button(action: { Task { await lookup() } }) {
                Label("查词", systemImage: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.blue)
                    .cornerRadius(8)
            }
            .disabled(isLoading || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .frame(maxWidth: 720)
    }

    private func lookupResultSection(for word: Word) -> some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(word.word)
                            .font(.system(size: 44, weight: .bold))

                        Button(action: { speak(word: word.word, meanings: word.meanings) }) {
                            Image(systemName: "speaker.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }

                    Text(word.meanings.joined(separator: "；"))
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundColor(.green)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        Text(word.phonetic)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                        Text("近似拼读: \(PronunciationGuide.approximatePinyin(from: word.phonetic))")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.08))
                            .foregroundColor(.blue)
                            .cornerRadius(6)
                    }

                    Text(word.partOfSpeech)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(6)
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 8) {
                    Text("已加入学习列表")
                        .font(.headline)
                    Label("每日学习、考试会使用这个词", systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("保存位置: 自定义词库")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(width: 280, alignment: .leading)
                .background(Color.green.opacity(0.06))
                .cornerRadius(12)
            }

            HStack(alignment: .top, spacing: 16) {
                if !word.example.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("💬 例句")
                            .font(.headline)
                        Text(word.example)
                        if !word.exampleTranslation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(word.exampleTranslation)
                                .foregroundColor(.secondary)
                        }

                        relatedWordsSection(for: word)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.06))
                    .cornerRadius(12)
                }

                if !word.memoryTips.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("✨ AI 记忆结果")
                            .font(.headline)
                        ForEach(displayLines(from: word.memoryTips), id: \.self) { line in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.blue)
                                    .padding(.top, 2)
                                Text(line)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.45))
                            .cornerRadius(8)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.06))
                    .cornerRadius(12)
                }
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(14)
    }

    private func lookup() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }

        do {
            let result = try await AIService.shared.lookupWord(trimmed)
            let word = result.toWord()
            WordDatabaseService.shared.addLookupWord(word)
            await MainActor.run {
                lookupWord = word
                query = word.word
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "查词失败: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }

    private func speak(word: String, meanings: [String]) {
        speechSynthesizer.stopSpeaking(at: .immediate)
        let englishUtterance = AVSpeechUtterance(string: word)
        englishUtterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        englishUtterance.rate = 0.5
        speechSynthesizer.speak(englishUtterance)

        let chineseText = meanings.joined(separator: "，")
        guard !chineseText.isEmpty else { return }
        let chineseUtterance = AVSpeechUtterance(string: chineseText)
        chineseUtterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        chineseUtterance.rate = 0.48
        speechSynthesizer.speak(chineseUtterance)
    }

    private func displayLines(from text: String) -> [String] {
        let separators = CharacterSet.newlines.union(CharacterSet(charactersIn: "；;"))
        let lines = text.components(separatedBy: separators)
            .map { line in
                line.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: #"^[-•*]\s*"#, with: "", options: .regularExpression)
                    .replacingOccurrences(of: #"^\d+[\.\)、)]\s*"#, with: "", options: .regularExpression)
            }
            .filter { !$0.isEmpty }

        return lines.isEmpty ? [text] : lines
    }

    private func relatedWordsSection(for word: Word) -> some View {
        let items = relatedWordItems(for: word)

        return Group {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("衍生词 / 常用组合")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], alignment: .leading, spacing: 8) {
                        ForEach(items, id: \.self) { item in
                            Text(item)
                                .font(.caption)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Color.orange.opacity(0.14))
                                .cornerRadius(7)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private func relatedWordItems(for word: Word) -> [String] {
        var items: [String] = []

        if let phrase = phraseFromExample(for: word) {
            items.append(phrase)
        }

        for synonym in word.synonyms.prefix(5) where !items.contains(synonym) {
            items.append(synonym)
        }

        return items
    }

    private func phraseFromExample(for word: Word) -> String? {
        let tokens = word.example
            .replacingOccurrences(of: #"[^A-Za-z'\s-]"#, with: "", options: .regularExpression)
            .split(separator: " ")
            .map(String.init)
        guard let index = tokens.firstIndex(where: { normalizedSpelling($0) == normalizedSpelling(word.word) }) else {
            return nil
        }

        let start = max(0, index - 1)
        let end = min(tokens.count - 1, index + 2)
        let phrase = tokens[start...end].joined(separator: " ")
        return phrase == word.word ? nil : phrase
    }

    private func normalizedSpelling(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

#Preview { LookupView() }
