import Foundation

// MARK: - 查词后加入学习的单词词库
class CustomWordStore {
    static let shared = CustomWordStore()

    private let storeURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("EngMaster", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        storeURL = dir.appendingPathComponent("custom_words.json")
    }

    func loadWords() -> [Word] {
        loadEntries().map { $0.toWord() }
    }

    func saveWord(_ word: Word) {
        var entries = loadEntries()
        let key = normalizedKey(word.word)
        entries.removeAll { normalizedKey($0.word) == key }
        entries.append(WordEntry(
            word: word.word,
            phonetic: word.phonetic,
            partOfSpeech: word.partOfSpeech,
            meanings: word.meanings,
            example: word.example,
            exampleTranslation: word.exampleTranslation,
            category: word.category.rawValue,
            difficulty: word.difficulty,
            memoryTips: word.memoryTips,
            synonyms: word.synonyms
        ))
        saveEntries(entries)
    }

    private func loadEntries() -> [WordEntry] {
        guard let data = try? Data(contentsOf: storeURL) else { return [] }
        return (try? decoder.decode([WordEntry].self, from: data)) ?? []
    }

    private func saveEntries(_ entries: [WordEntry]) {
        if let data = try? encoder.encode(entries) {
            try? data.write(to: storeURL)
        }
    }

    private func normalizedKey(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
