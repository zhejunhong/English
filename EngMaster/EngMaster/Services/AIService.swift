import Foundation

// MARK: - AI サービス
class AIService {
    static let shared = AIService()
    
    private let apiKey: String
    private let baseURL = "https://dashscope.aliyuncs.com/compatible-mode/v1"
    
    private init() {
        // .envファイルからAPIキーを読み込む
        self.apiKey = Self.loadAPIKey()
    }
    
    private static func loadAPIKey() -> String {
        // fanyiディレクトリの.envファイルを読み込む
        let homeDir = NSHomeDirectory()
        let fanyiEnvPath = (homeDir as NSString).appendingPathComponent("fanyi/fanyi/.env")
        
        if let envContent = try? String(contentsOfFile: fanyiEnvPath, encoding: .utf8) {
            for line in envContent.components(separatedBy: .newlines) {
                if line.hasPrefix("DASHSCOPE_API_KEY=") {
                    let key = line.replacingOccurrences(of: "DASHSCOPE_API_KEY=", with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if !key.isEmpty && key != "your_dashscope_api_key_here" {
                        return key
                    }
                }
            }
        }
        
        // アプリバンドル内の.envも試す
        if let bundlePath = Bundle.main.path(forResource: ".env", ofType: nil),
           let envContent = try? String(contentsOfFile: bundlePath, encoding: .utf8) {
            for line in envContent.components(separatedBy: .newlines) {
                if line.hasPrefix("DASHSCOPE_API_KEY=") {
                    return line.replacingOccurrences(of: "DASHSCOPE_API_KEY=", with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }
        
        return ""
    }
    
    var isConfigured: Bool {
        !apiKey.isEmpty
    }
    
    // MARK: - 単語解説を生成
    func generateWordExplanation(word: String, context: String) async throws -> WordExplanation {
        let prompt = """
        你是一个专业的英语教师，正在教学生学习英语。请用中文详细解释以下英语单词：

        单词: \(word)
        上下文: \(context)

        请按以下格式回答（严格遵守JSON格式）：
        {
            "meaning": "单词的中文意思（详细）",
            "memoryTip": "3到5条记忆技巧，每条单独一行。请包含词根/拆词、谐音或联想、场景画面、常见搭配、易混词区分中最适合的几种",
            "usage": "使用场景和常见搭配",
            "example": "一个实用的例句",
            "exampleTranslation": "例句的中文翻译"
        }

        请确保：
        1. 解释要详细、易懂
        2. 记忆技巧要比词库里的短提示更具体、更好懂，不要只写一句话
        3. 例句要贴近实际使用场景
        4. 只返回JSON，不要有其他内容
        """
        
        let messages = [
            ChatMessage(role: "system", content: "你是一个专业的英语教师，擅长用中文解释英语单词和语法。"),
            ChatMessage(role: "user", content: prompt)
        ]
        
        let response = try await chatCompletion(messages: messages, model: "qwen-flash")
        
        // JSON解析
        if let data = response.data(using: .utf8),
           let explanation = try? JSONDecoder().decode(WordExplanation.self, from: data) {
            return explanation
        }
        
        // 解析失败時のフォールバック
        return WordExplanation(
            meaning: response,
            memoryTip: "请查阅词典获取记忆技巧",
            usage: "请参考例句",
            example: "",
            exampleTranslation: ""
        )
    }

    // MARK: - 单词记忆技巧をストリーミング生成
    func streamWordMemoryTips(word: String, context: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard !apiKey.isEmpty else {
                        throw AIError.apiKeyNotConfigured
                    }

                    let prompt = """
                    请只为这个英语单词生成 3 到 5 条中文记忆技巧，不要解释含义，不要写用法搭配。

                    单词: \(word)
                    中文意思: \(context)

                    要求：
                    1. 每条单独一行
                    2. 尽量好懂、好记、适合初学者
                    3. 优先使用拆词、谐音联想、画面联想、易混词区分
                    4. 不要输出 JSON，不要输出标题
                    """

                    let messages = [
                        ChatMessage(role: "system", content: "你是一个英语单词记忆教练，只输出简洁、好懂的中文记忆技巧。"),
                        ChatMessage(role: "user", content: prompt)
                    ]

                    let url = URL(string: "\(baseURL)/chat/completions")!
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let requestBody = ChatRequestBody(
                        model: "qwen-flash",
                        messages: messages,
                        temperature: 0.7,
                        maxTokens: 700,
                        stream: true
                    )

                    request.httpBody = try JSONEncoder().encode(requestBody)
                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw AIError.networkError
                    }

                    guard httpResponse.statusCode == 200 else {
                        throw AIError.apiError("API请求失败: \(httpResponse.statusCode)")
                    }

                    for try await line in bytes.lines {
                        guard line.hasPrefix("data: ") else { continue }
                        let payload = String(line.dropFirst(6))
                        if payload == "[DONE]" { break }
                        guard let data = payload.data(using: .utf8),
                              let chunk = try? JSONDecoder().decode(ChatStreamResponse.self, from: data),
                              let content = chunk.choices.first?.delta.content,
                              !content.isEmpty else {
                            continue
                        }
                        continuation.yield(content)
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
    
    // MARK: - 文法解説を生成
    func generateGrammarExplanation(topic: String) async throws -> GrammarExplanation {
        let prompt = """
        你是一个专业的英语语法教师。请用中文详细解释以下语法知识点：

        语法主题: \(topic)

        请按以下格式回答（严格遵守JSON格式）：
        {
            "title": "语法主题名称",
            "explanation": "详细解释（中文）",
            "rules": ["规则1", "规则2", "规则3"],
            "examples": [
                {"english": "例句1", "chinese": "中文翻译1"},
                {"english": "例句2", "chinese": "中文翻译2"}
            ],
            "commonMistakes": ["常见错误1", "常见错误2"],
            "practiceTip": "练习建议"
        }

        请确保：
        1. 解释要清晰、系统
        2. 例句要实用、贴近生活
        3. 常见错误要指出中式英语易错点
        4. 只返回JSON，不要有其他内容
        """
        
        let messages = [
            ChatMessage(role: "system", content: "你是一个专业的英语语法教师，擅长用中文解释英语语法。"),
            ChatMessage(role: "user", content: prompt)
        ]
        
        let response = try await chatCompletion(messages: messages, model: "qwen-flash")
        
        if let data = response.data(using: .utf8),
           let grammar = try? JSONDecoder().decode(GrammarExplanation.self, from: data) {
            return grammar
        }
        
        return GrammarExplanation(
            title: topic,
            explanation: response,
            rules: [],
            examples: [],
            commonMistakes: [],
            practiceTip: "请多做练习"
        )
    }

    // MARK: - 查词
    func lookupWord(_ word: String) async throws -> WordLookupResult {
        let prompt = """
        请查询这个英语单词，并用中文返回适合英语学习 App 使用的结果。

        单词: \(word)

        请严格返回 JSON：
        {
            "word": "规范英文单词，小写或常用写法",
            "phonetic": "美式音标，带 / /",
            "partOfSpeech": "词性，中文",
            "meanings": ["中文意思1", "中文意思2"],
            "example": "一个简单实用的英文例句",
            "exampleTranslation": "例句中文翻译",
            "memoryTips": "3到5条中文记忆结果，每条单独一行",
            "synonyms": ["英文近义词1", "英文近义词2"]
        }

        要求：
        1. 中文意思要清楚、常用，适合初学者
        2. 如果输入不是英语单词，请尽量纠正为最接近的英语词
        3. 只返回 JSON，不要输出其他文字
        """

        let messages = [
            ChatMessage(role: "system", content: "你是一个英语词典和单词记忆教练，输出严格 JSON。"),
            ChatMessage(role: "user", content: prompt)
        ]

        let response = try await chatCompletion(messages: messages, model: "qwen-flash")
        if let data = extractJSON(from: response).data(using: .utf8),
           let result = try? JSONDecoder().decode(WordLookupResult.self, from: data) {
            return result.withFallback(query: word)
        }

        return WordLookupResult.fallback(query: word, rawResponse: response)
    }
    
    // MARK: - クイズ問題生成
    func generateQuiz(word: String, meaning: String, type: QuizType) async throws -> QuizQuestion {
        let prompt = """
        请为以下英语单词生成一道测试题：

        单词: \(word)
        意思: \(meaning)
        题型: \(type.displayName)

        请按以下格式回答（严格遵守JSON格式）：
        {
            "question": "题目内容",
            "options": ["选项A", "选项B", "选项C", "选项D"],
            "correctAnswer": "正确答案（从options中选择）",
            "explanation": "解析（为什么选这个答案）"
        }

        要求：
        1. 选项要有迷惑性，但只有一个正确答案
        2. 其他选项要是常见的错误选项
        3. 只返回JSON，不要有其他内容
        """
        
        let messages = [
            ChatMessage(role: "system", content: "你是一个专业的英语测试出题老师。"),
            ChatMessage(role: "user", content: prompt)
        ]
        
        let response = try await chatCompletion(messages: messages, model: "qwen-flash")
        
        if let data = response.data(using: .utf8),
           let quiz = try? JSONDecoder().decode(QuizQuestion.self, from: data) {
            return quiz
        }
        
        return QuizQuestion(
            question: "\(word) 的中文意思是？",
            options: [meaning, "选项B", "选项C", "选项D"],
            correctAnswer: meaning,
            explanation: "正确答案是 \(meaning)"
        )
    }
    
    // MARK: - チャット補完（非ストリーミング）
    private func chatCompletion(messages: [ChatMessage], model: String = "qwen-flash") async throws -> String {
        guard !apiKey.isEmpty else {
            throw AIError.apiKeyNotConfigured
        }
        
        let url = URL(string: "\(baseURL)/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody = ChatRequestBody(
            model: model,
            messages: messages,
            temperature: 0.7,
            maxTokens: 1400
        )
        
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError
        }
        
        guard httpResponse.statusCode == 200 else {
            throw AIError.apiError("API请求失败: \(httpResponse.statusCode)")
        }
        
        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chatResponse.choices.first?.message.content else {
            throw AIError.invalidResponse
        }
        
        return content
    }

    private func extractJSON(from text: String) -> String {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```JSON", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard let start = cleaned.firstIndex(of: "{"),
              let end = cleaned.lastIndex(of: "}"),
              start <= end else {
            return cleaned
        }

        return String(cleaned[start...end])
    }
}

// MARK: - AI リクエスト/レスポンスモデル
struct ChatMessage: Codable {
    let role: String
    let content: String
}

struct ChatRequestBody: Codable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double
    let maxTokens: Int
    var stream: Bool = false
    
    enum CodingKeys: String, CodingKey {
        case model, messages, temperature, stream
        case maxTokens = "max_tokens"
    }
}

struct ChatResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}

struct ChatStreamResponse: Codable {
    struct Choice: Codable {
        struct Delta: Codable {
            let content: String?
        }
        let delta: Delta
    }
    let choices: [Choice]
}

// MARK: - AI 解説モデル
struct WordExplanation: Codable {
    let meaning: String
    let memoryTip: String
    let usage: String
    let example: String
    let exampleTranslation: String
}

struct WordLookupResult: Codable {
    let word: String
    let phonetic: String
    let partOfSpeech: String
    let meanings: [String]
    let example: String
    let exampleTranslation: String
    let memoryTips: String
    let synonyms: [String]

    enum CodingKeys: String, CodingKey {
        case word, phonetic, partOfSpeech, meanings, example, exampleTranslation, memoryTips, synonyms
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        word = Self.decodeString(container, .word)
        phonetic = Self.decodeString(container, .phonetic)
        partOfSpeech = Self.decodeString(container, .partOfSpeech, fallback: "未知")
        meanings = Self.decodeStringArray(container, .meanings)
        example = Self.decodeString(container, .example)
        exampleTranslation = Self.decodeString(container, .exampleTranslation)
        memoryTips = Self.decodeStringArray(container, .memoryTips).joined(separator: "\n")
        synonyms = Self.decodeStringArray(container, .synonyms)
    }

    init(word: String, phonetic: String, partOfSpeech: String, meanings: [String], example: String, exampleTranslation: String, memoryTips: String, synonyms: [String]) {
        self.word = word
        self.phonetic = phonetic
        self.partOfSpeech = partOfSpeech
        self.meanings = meanings
        self.example = example
        self.exampleTranslation = exampleTranslation
        self.memoryTips = memoryTips
        self.synonyms = synonyms
    }

    func toWord() -> Word {
        Word(
            id: word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            word: word,
            phonetic: phonetic,
            partOfSpeech: partOfSpeech,
            meanings: meanings,
            example: example,
            exampleTranslation: exampleTranslation,
            category: .daily,
            difficulty: 1,
            memoryTips: memoryTips,
            synonyms: synonyms
        )
    }

    func withFallback(query: String) -> WordLookupResult {
        WordLookupResult(
            word: word.isEmpty ? query : word,
            phonetic: phonetic,
            partOfSpeech: partOfSpeech.isEmpty ? "未知" : partOfSpeech,
            meanings: meanings.isEmpty ? ["未能解析中文意思，请重新查询"] : meanings,
            example: example,
            exampleTranslation: exampleTranslation,
            memoryTips: memoryTips,
            synonyms: synonyms
        )
    }

    static func fallback(query: String, rawResponse: String) -> WordLookupResult {
        let cleaned = rawResponse
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```JSON", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let lines = cleaned
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let meaningLines = lines.filter { line in
            line.contains("意思") || line.contains("含义") || line.contains("翻译") || line.contains("：")
        }

        return WordLookupResult(
            word: query,
            phonetic: "",
            partOfSpeech: "未知",
            meanings: meaningLines.isEmpty ? ["AI 已返回内容，但格式不标准"] : Array(meaningLines.prefix(3)),
            example: "",
            exampleTranslation: "",
            memoryTips: lines.filter { !$0.contains("{") && !$0.contains("}") && !$0.contains("\":") }.prefix(5).joined(separator: "\n"),
            synonyms: []
        )
    }

    private static func decodeString(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys, fallback: String = "") -> String {
        if let value = (try? container.decodeIfPresent(String.self, forKey: key)) ?? nil {
            return value
        }
        if let values = (try? container.decodeIfPresent([String].self, forKey: key)) ?? nil,
           let first = values.first {
            return first
        }
        return fallback
    }

    private static func decodeStringArray(_ container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) -> [String] {
        if let values = (try? container.decodeIfPresent([String].self, forKey: key)) ?? nil {
            return values
        }
        if let value = (try? container.decodeIfPresent(String.self, forKey: key)) ?? nil {
            return splitTextList(value)
        }
        return []
    }

    private static func splitTextList(_ text: String) -> [String] {
        let separators = CharacterSet.newlines.union(CharacterSet(charactersIn: "；;"))
        let parts = text.components(separatedBy: separators)
            .map { item in
                item.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: #"^[-•*]\s*"#, with: "", options: .regularExpression)
                    .replacingOccurrences(of: #"^\d+[\.\)、)]\s*"#, with: "", options: .regularExpression)
            }
            .filter { !$0.isEmpty }
        return parts.isEmpty && !text.isEmpty ? [text] : parts
    }
}

struct GrammarExplanation: Codable {
    let title: String
    let explanation: String
    let rules: [String]
    let examples: [GrammarExample]
    let commonMistakes: [String]
    let practiceTip: String
}

struct GrammarExample: Codable, Identifiable {
    var id: String { english }
    let english: String
    let chinese: String
    
    enum CodingKeys: String, CodingKey {
        case english, chinese
    }
}

struct QuizQuestion: Codable {
    let question: String
    let options: [String]
    let correctAnswer: String
    let explanation: String
}

// MARK: - AI エラー
enum AIError: LocalizedError {
    case apiKeyNotConfigured
    case networkError
    case apiError(String)
    case invalidResponse
    
    var errorDescription: String? {
        switch self {
        case .apiKeyNotConfigured: return "API Key 未配置。请确保 fanyi/.env 文件中包含有效的 DASHSCOPE_API_KEY"
        case .networkError: return "网络错误，请检查网络连接"
        case .apiError(let msg): return "API 错误: \(msg)"
        case .invalidResponse: return "无效的 API 响应"
        }
    }
}
