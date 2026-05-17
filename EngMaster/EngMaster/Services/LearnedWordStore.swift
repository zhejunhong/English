import Foundation

// MARK: - 已学会单词标记
class LearnedWordStore {
    static let shared = LearnedWordStore()

    private let storeURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("EngMaster", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        storeURL = dir.appendingPathComponent("learned_words.json")
    }

    func isLearned(_ word: String) -> Bool {
        loadKeys().contains(normalizedKey(word))
    }

    func markLearned(_ word: String) {
        var keys = loadKeys()
        keys.insert(normalizedKey(word))
        saveKeys(keys)
    }

    private func loadKeys() -> Set<String> {
        guard let data = try? Data(contentsOf: storeURL),
              let keys = try? decoder.decode([String].self, from: data) else {
            return []
        }
        return Set(keys)
    }

    private func saveKeys(_ keys: Set<String>) {
        if let data = try? encoder.encode(Array(keys).sorted()) {
            try? data.write(to: storeURL)
        }
    }

    private func normalizedKey(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
