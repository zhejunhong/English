import Foundation

// MARK: - 单词数据模型（JSON解码用）
struct WordEntry: Codable {
    let word: String
    let phonetic: String
    let partOfSpeech: String
    let meanings: [String]
    let example: String
    let exampleTranslation: String
    let category: String
    let difficulty: Int
    let memoryTips: String
    let synonyms: [String]
    
    func toWord() -> Word {
        let cat: WordCategory
        switch category {
        case "business": cat = .business
        case "office": cat = .office
        case "development": cat = .development
        case "grammar": cat = .grammar
        case "daily": cat = .daily
        default: cat = .daily
        }
        return Word(
            word: word,
            phonetic: phonetic,
            partOfSpeech: partOfSpeech,
            meanings: meanings,
            example: example,
            exampleTranslation: exampleTranslation,
            category: cat,
            difficulty: difficulty,
            memoryTips: memoryTips,
            synonyms: synonyms
        )
    }
}

// MARK: - 单词数据库服务
class WordDatabaseService {
    static let shared = WordDatabaseService()
    
    lazy var initialWords: [Word] = {
        loadWords()
    }()
    
    private func loadWords() -> [Word] {
        // 查找 words.json：先找 exe 同级目录，再找 Bundle
        let executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        let possibleURLs: [URL] = [
            executableURL.deletingLastPathComponent().appendingPathComponent("words.json"),
            Bundle.main.resourceURL?.appendingPathComponent("words.json"),
            Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/words.json"),
            Bundle.main.url(forResource: "words", withExtension: "json")
        ].compactMap { $0 }
        
        guard let url = possibleURLs.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            print("❌ words.json 未找到，搜索路径: \(possibleURLs.map(\.path))")
            return []
        }
        
        do {
            let data = try Data(contentsOf: url)
            let entries = try JSONDecoder().decode([WordEntry].self, from: data)
            var words = entries.map { $0.toWord() }
            mergeCustomWords(into: &words)
            for word in words {
                if let savedMemory = WordExplanationCacheService.shared.getCachedExplanation(wordKey: word.word)?.memoryTip,
                   !savedMemory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    word.memoryTips = savedMemory
                }
            }
            print("✅ 加载了 \(words.count) 个单词")
            return words
        } catch {
            print("❌ 单词数据加载失败: \(error)")
            return []
        }
    }
    
    func getWords(byCategory category: WordCategory) -> [Word] {
        initialWords.filter { $0.category == category }
    }
    
    func getTodaysWords(count: Int = 10) -> [Word] {
        let learningWords = initialWords.filter { !LearnedWordStore.shared.isLearned($0.word) }
        guard !learningWords.isEmpty else { return [] }

        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let totalWords = learningWords.count
        let startIndex = (dayOfYear * count) % totalWords
        var selectedWords: [Word] = []
        var index = startIndex
        while selectedWords.count < count && selectedWords.count < totalWords {
            let word = learningWords[index % totalWords]
            if !selectedWords.contains(where: { $0.id == word.id }) {
                selectedWords.append(word)
            }
            index += 1
        }
        return selectedWords
    }
    
    func getRandomWords(count: Int, exclude ids: [String] = []) -> [Word] {
        let filtered = initialWords.filter { !ids.contains($0.id) }
        let shuffled = filtered.shuffled()
        return Array(shuffled.prefix(count))
    }

    func addLookupWord(_ word: Word) {
        let key = normalizedKey(word.word)
        if let index = initialWords.firstIndex(where: { normalizedKey($0.word) == key }) {
            initialWords[index] = word
        } else {
            initialWords.append(word)
        }
        CustomWordStore.shared.saveWord(word)
        if !word.memoryTips.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let explanation = WordExplanation(
                meaning: "",
                memoryTip: word.memoryTips,
                usage: "",
                example: "",
                exampleTranslation: ""
            )
            WordExplanationCacheService.shared.saveExplanation(explanation, wordKey: word.word)
        }
    }

    private func mergeCustomWords(into words: inout [Word]) {
        for customWord in CustomWordStore.shared.loadWords() {
            let key = normalizedKey(customWord.word)
            if let index = words.firstIndex(where: { normalizedKey($0.word) == key }) {
                words[index] = customWord
            } else {
                words.append(customWord)
            }
        }
    }

    private func normalizedKey(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
