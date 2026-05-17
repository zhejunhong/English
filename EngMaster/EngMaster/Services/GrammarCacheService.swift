import Foundation

// MARK: - 语法讲解缓存服务
class GrammarCacheService {
    static let shared = GrammarCacheService()
    
    private let cacheDir: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    private init() {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        cacheDir = dir.appendingPathComponent("grammar_cache")
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
    }
    
    func getCachedExplanation(topicId: String) -> GrammarExplanation? {
        let fileURL = cacheDir.appendingPathComponent("\(topicId).json")
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? decoder.decode(GrammarExplanation.self, from: data)
    }
    
    func saveExplanation(_ explanation: GrammarExplanation, topicId: String) {
        let fileURL = cacheDir.appendingPathComponent("\(topicId).json")
        if let data = try? encoder.encode(explanation) {
            try? data.write(to: fileURL)
        }
    }
    
    func hasCachedExplanation(topicId: String) -> Bool {
        let fileURL = cacheDir.appendingPathComponent("\(topicId).json")
        return FileManager.default.fileExists(atPath: fileURL.path)
    }
}
