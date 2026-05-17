import SwiftUI
import SwiftData
import AVFoundation

// MARK: - 每日学习画面
struct DailyLearningView: View {
    @State private var words: [Word] = []
    @State private var currentWordIndex = 0
    @State private var aiExplanation: WordExplanation?
    @State private var streamingMemoryTip = ""
    @State private var isLoadingAI = false
    @State private var startTime = Date()
    @State private var speechSynthesizer = AVSpeechSynthesizer()
    @State private var aiError: String?
    @State private var spellingAttempts = Array(repeating: "", count: 5)
    @State private var spellingSubmitted = Array(repeating: false, count: 5)
    @FocusState private var focusedSpellingIndex: Int?
    @AppStorage("autoSpeakOnWordChange") private var autoSpeakOnWordChange = false
    
    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 20) {
                // ヘッダー
                Text("📖 每日学习")
                    .font(.title)
                    .fontWeight(.bold)

                if words.isEmpty {
                    ProgressView("加载单词中...")
                        .onAppear { loadTodaysWords() }
                } else if currentWordIndex < words.count {
                    wordCardSection
                } else {
                    Text("今日学习完成！🎉")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
            .padding(16)
        }
        .onAppear { startTime = Date() }
        .onDisappear { saveDailyRecord() }
    }
    
    // MARK: - 単語カード
    private var wordCardSection: some View {
        let word = words[currentWordIndex]
        
        return VStack(spacing: 16) {
            // カテゴリー・難易度
            HStack {
                Text(word.category.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(categoryColor(for: word.category))
                    .foregroundColor(.white)
                    .cornerRadius(8)
                
                Spacer()

                Button(action: markCurrentWordLearned) {
                    Label("已学会", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.green.opacity(0.12))
                        .foregroundColor(.green)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
                
                HStack(spacing: 2) {
                    ForEach(0..<5) { i in
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(i < word.difficulty ? .yellow : .gray.opacity(0.3))
                    }
                }
            }
            
            navigationSection
            autoSpeakSection
            
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(word.word)
                            .font(.system(size: 42, weight: .bold))
                        
                        Button(action: {
                            speak(word: word.word, meanings: word.meanings)
                        }) {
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
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)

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

                spellingPracticeSection(for: word)
                    .frame(width: 340)
            }
            
            Divider()
            
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    if !word.example.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("💬 例句")
                                .font(.headline)
                            Text(word.example)
                            if !word.exampleTranslation.isEmpty {
                                Text(word.exampleTranslation)
                                    .foregroundColor(.secondary)
                            }

                            relatedWordsSection(for: word)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.orange.opacity(0.05))
                        .cornerRadius(12)
                    }

                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 12) {
                    let memoryText = currentMemoryTipText

                    if !memoryText.isEmpty || isLoadingAI {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("✨ AI 记忆结果")
                                    .font(.headline)
                                Spacer()
                                if isLoadingAI {
                                    ProgressView()
                                        .scaleEffect(0.65)
                                }
                            }
                            
                            ForEach(displayMemoryLines(from: memoryText), id: \.self) { line in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.blue)
                                        .padding(.top, 2)
                                    Text(line)
                                        .lineLimit(nil)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white.opacity(0.45))
                                .cornerRadius(8)
                            }

                            if isLoadingAI && memoryText.isEmpty {
                                Text("正在接收 AI 记忆技巧...")
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.blue.opacity(0.05))
                        .cornerRadius(12)
                    } else if let aiError = aiError {
                        Text(aiError)
                            .foregroundColor(.red)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.05))
                            .cornerRadius(12)
                    } else {
                        Text("正在准备 AI 记忆结果...")
                            .foregroundColor(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.blue.opacity(0.05))
                            .cornerRadius(12)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - ナビゲーション
    private var navigationSection: some View {
        ZStack {
            HStack(spacing: 18) {
                Button(action: goToPreviousWord) {
                    Label("上一词", systemImage: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(currentWordIndex > 0 ? Color.blue.opacity(0.12) : Color.gray.opacity(0.08))
                        .foregroundColor(currentWordIndex > 0 ? .blue : .gray.opacity(0.45))
                        .cornerRadius(8)
                }
                .disabled(currentWordIndex == 0)
                
                Text("\(currentWordIndex + 1) / \(words.count)")
                    .font(.system(size: 18, weight: .bold))
                    .fontWeight(.bold)
                
                Button(action: goToNextWord) {
                    Label("下一词", systemImage: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(currentWordIndex < words.count - 1 ? Color.blue.opacity(0.12) : Color.gray.opacity(0.08))
                        .foregroundColor(currentWordIndex < words.count - 1 ? .blue : .gray.opacity(0.45))
                        .cornerRadius(8)
                }
                .disabled(currentWordIndex >= words.count - 1)
            }

            HStack {
                Button(action: goToPreviousWord) {
                    EmptyView()
                }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(currentWordIndex == 0 || focusedSpellingIndex != nil)
                .opacity(0)

                Button(action: goToNextWord) {
                    EmptyView()
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(currentWordIndex >= words.count - 1 || focusedSpellingIndex != nil)
                .opacity(0)
            }
            .frame(width: 1, height: 1)
        }
    }

    private var autoSpeakSection: some View {
        Toggle(isOn: $autoSpeakOnWordChange) {
            Label("切换单词时自动发音", systemImage: "speaker.wave.2.fill")
                .font(.system(size: 14, weight: .medium))
        }
        .toggleStyle(.switch)
        .frame(maxWidth: 280)
    }

    private func spellingPracticeSection(for word: Word) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("拼写练习")
                .font(.subheadline)
                .fontWeight(.semibold)

            ForEach(0..<5, id: \.self) { index in
                HStack(spacing: 8) {
                    Text("\(index + 1)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .frame(width: 18)

                    TextField("输入单词后按回车", text: $spellingAttempts[index])
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .font(.system(size: 14, design: .monospaced))
                        .disableAutocorrection(true)
                        .focused($focusedSpellingIndex, equals: index)
                        .onSubmit {
                            submitSpellingAttempt(index, for: word)
                        }

                    spellingResultIcon(at: index, for: word)
                        .frame(width: 24)
                }
            }
        }
        .padding(10)
        .background(Color.gray.opacity(0.06))
        .cornerRadius(12)
    }
    
    // MARK: - ヘルパー
    private func loadTodaysWords() {
        words = WordDatabaseService.shared.getTodaysWords(count: 10)
        currentWordIndex = 0
        resetSpellingPractice()
        prepareAIExplanationForCurrentWord()
        startTime = Date()
        print("📚 加载了 \(words.count) 个单词")
    }

    private func goToPreviousWord() {
        guard currentWordIndex > 0 else { return }
        currentWordIndex -= 1
        resetSpellingPractice()
        prepareAIExplanationForCurrentWord()
        speakCurrentWordIfNeeded()
    }

    private func goToNextWord() {
        guard currentWordIndex < words.count - 1 else { return }
        currentWordIndex += 1
        resetSpellingPractice()
        prepareAIExplanationForCurrentWord()
        speakCurrentWordIfNeeded()
    }

    private func markCurrentWordLearned() {
        guard currentWordIndex < words.count else { return }
        let word = words[currentWordIndex]
        LearnedWordStore.shared.markLearned(word.word)
        words.remove(at: currentWordIndex)
        if currentWordIndex >= words.count {
            currentWordIndex = max(words.count - 1, 0)
        }
        resetSpellingPractice()
        if !words.isEmpty {
            prepareAIExplanationForCurrentWord()
            speakCurrentWordIfNeeded()
        } else {
            aiExplanation = nil
            streamingMemoryTip = ""
            isLoadingAI = false
        }
    }

    private func prepareAIExplanationForCurrentWord() {
        aiError = nil
        streamingMemoryTip = ""
        isLoadingAI = false
        guard currentWordIndex < words.count else {
            aiExplanation = nil
            return
        }

        let word = words[currentWordIndex]
        if let cached = WordExplanationCacheService.shared.getCachedExplanation(wordKey: word.word) {
            aiExplanation = cached
        } else {
            aiExplanation = nil
            Task { await loadAIExplanation(for: word) }
        }
    }
    
    private func loadAIExplanation(for word: Word) async {
        guard AIService.shared.isConfigured else {
            await MainActor.run {
                aiError = "⚠️ API キーが設定されていません。設定を確認してください。"
                isLoadingAI = false
            }
            return
        }
        
        await MainActor.run {
            isLoadingAI = true
            aiError = nil
            aiExplanation = nil
            streamingMemoryTip = ""
        }
        
        do {
            var accumulated = ""
            let stream = AIService.shared.streamWordMemoryTips(
                word: word.word,
                context: word.meanings.joined(separator: "、")
            )

            for try await chunk in stream {
                accumulated += chunk
                await MainActor.run {
                    if currentWordIndex < words.count && words[currentWordIndex].id == word.id {
                        streamingMemoryTip = accumulated
                    }
                }
            }

            let explanation = WordExplanation(
                meaning: "",
                memoryTip: accumulated,
                usage: "",
                example: "",
                exampleTranslation: ""
            )
            WordExplanationCacheService.shared.saveExplanation(explanation, wordKey: word.word)
            await MainActor.run {
                if currentWordIndex < words.count && words[currentWordIndex].id == word.id {
                    words[currentWordIndex].memoryTips = accumulated
                    aiExplanation = explanation
                    streamingMemoryTip = ""
                    isLoadingAI = false
                }
            }
        } catch {
            await MainActor.run {
                if currentWordIndex < words.count && words[currentWordIndex].id == word.id {
                    aiError = "❌ AI 记忆结果生成失败: \(error.localizedDescription)"
                    isLoadingAI = false
                }
            }
            print("❌ AI解説生成エラー: \(error)")
        }
    }

    private var currentMemoryTipText: String {
        if !streamingMemoryTip.isEmpty {
            return streamingMemoryTip
        }
        return aiExplanation?.memoryTip ?? ""
    }

    private func cleanedLines(from text: String) -> [String] {
        let separators = CharacterSet.newlines.union(CharacterSet(charactersIn: "；;"))
        return text.components(separatedBy: separators)
            .map { line in
                line.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: #"^[-•*]\s*"#, with: "", options: .regularExpression)
                    .replacingOccurrences(of: #"^\d+[\.\)、)]\s*"#, with: "", options: .regularExpression)
            }
            .filter { !$0.isEmpty }
    }

    private func displayMemoryLines(from text: String) -> [String] {
        let lines = cleanedLines(from: text)
        if !lines.isEmpty {
            return lines
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? [] : [trimmed]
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
    
    private func categoryColor(for category: WordCategory) -> Color {
        switch category {
        case .business: return .blue
        case .office: return .green
        case .development: return .orange
        case .grammar: return .purple
        case .daily: return .pink
        }
    }
    
    private func saveDailyRecord() {
        let timeSpent = Date().timeIntervalSince(startTime)
        let record = DailyRecord(wordsLearned: words.count, timeSpent: timeSpent)
        Task { await StorageService.shared.saveDailyRecord(record: record) }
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

    private func speakCurrentWordIfNeeded() {
        guard autoSpeakOnWordChange, currentWordIndex < words.count else { return }
        let word = words[currentWordIndex]
        speak(word: word.word, meanings: word.meanings)
    }

    private func submitSpellingAttempt(_ index: Int, for word: Word) {
        guard spellingAttempts.indices.contains(index) else { return }
        spellingSubmitted[index] = true

        if index < spellingAttempts.count - 1 {
            focusedSpellingIndex = index + 1
        } else {
            focusedSpellingIndex = nil
        }
    }

    private func spellingResultIcon(at index: Int, for word: Word) -> some View {
        Group {
            if spellingSubmitted.indices.contains(index), spellingSubmitted[index] {
                if isSpellingCorrect(spellingAttempts[index], for: word) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                } else {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                }
            } else {
                Image(systemName: "circle")
                    .foregroundColor(.gray.opacity(0.3))
            }
        }
        .font(.system(size: 18))
    }

    private func isSpellingCorrect(_ input: String, for word: Word) -> Bool {
        normalizedSpelling(input) == normalizedSpelling(word.word)
    }

    private func normalizedSpelling(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func resetSpellingPractice() {
        spellingAttempts = Array(repeating: "", count: 5)
        spellingSubmitted = Array(repeating: false, count: 5)
        focusedSpellingIndex = nil
    }
}

#Preview {
    DailyLearningView()
}
