import Foundation

// MARK: - 单词 AI 记忆结果词库
class WordExplanationCacheService {
    static let shared = WordExplanationCacheService()

    private let memoryBankURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("EngMaster", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        memoryBankURL = dir.appendingPathComponent("word_memory_bank.json")
    }

    func getCachedExplanation(wordKey: String) -> WordExplanation? {
        loadMemoryBank()[normalizedKey(wordKey)]
    }

    func saveExplanation(_ explanation: WordExplanation, wordKey: String) {
        var memoryBank = loadMemoryBank()
        memoryBank[normalizedKey(wordKey)] = explanation
        saveMemoryBank(memoryBank)
    }

    private func loadMemoryBank() -> [String: WordExplanation] {
        guard let data = try? Data(contentsOf: memoryBankURL) else { return [:] }
        return (try? decoder.decode([String: WordExplanation].self, from: data)) ?? [:]
    }

    private func saveMemoryBank(_ memoryBank: [String: WordExplanation]) {
        if let data = try? encoder.encode(memoryBank) {
            try? data.write(to: memoryBankURL)
        }
    }

    private func normalizedKey(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
