import Foundation
import SwiftData

// MARK: - 単語モデル
@Model
class Word {
    @Attribute(.unique) var id: String
    var word: String               // 単語
    var phonetic: String           // 発音記号
    var partOfSpeech: String       // 品詞（名詞、動詞、形容詞など）
    var meanings: [String]         // 意味（複数可）
    var example: String            // 例文
    var exampleTranslation: String // 例文の中国語訳
    var category: WordCategory     // カテゴリー
    var difficulty: Int            // 難易度 (1-5)
    var memoryTips: String         // 記憶テクニック
    
    // AI解説用
    var aiExplanation: String?     // AIによる詳細解説
    var synonyms: [String]         // 類義語
    var antonyms: [String]         // 反意語
    
    // 学習データ
    @Relationship(deleteRule: .cascade) var progress: WordProgress?
    
    init(id: String = UUID().uuidString,
         word: String,
         phonetic: String = "",
         partOfSpeech: String = "",
         meanings: [String],
         example: String = "",
         exampleTranslation: String = "",
         category: WordCategory,
         difficulty: Int = 1,
         memoryTips: String = "",
         synonyms: [String] = [],
         antonyms: [String] = []) {
        self.id = id
        self.word = word
        self.phonetic = phonetic
        self.partOfSpeech = partOfSpeech
        self.meanings = meanings
        self.example = example
        self.exampleTranslation = exampleTranslation
        self.category = category
        self.difficulty = difficulty
        self.memoryTips = memoryTips
        self.synonyms = synonyms
        self.antonyms = antonyms
    }
}

// MARK: - 単語カテゴリー
enum WordCategory: String, Codable, CaseIterable {
    case business = "business"          // ビジネス英語
    case office = "office"              // オフィス英語
    case development = "development"    // ソフトウェア開発
    case grammar = "grammar"            // 文法
    case daily = "daily"                // 日常英会話
    
    var displayName: String {
        switch self {
        case .business: return "商务英语"
        case .office: return "办公室英语"
        case .development: return "软件开发英语"
        case .grammar: return "语法"
        case .daily: return "日常英语"
        }
    }
}

// MARK: - 単語進捗
@Model
class WordProgress {
    var wordId: String
    var timesViewed: Int           // 閲覧回数
    var timesCorrect: Int          // 正解回数
    var timesWrong: Int            // 間違い回数
    var lastReviewed: Date?        // 最終復習日
    var nextReview: Date?          // 次回復習日
    var masteryLevel: Double       // 習得度 (0.0 - 1.0)
    var isMastered: Bool           // 習得済みか
    
    @Relationship(inverse: \Word.progress) var word: Word?
    
    init(wordId: String = "") {
        self.wordId = wordId
        self.timesViewed = 0
        self.timesCorrect = 0
        self.timesWrong = 0
        self.lastReviewed = nil
        self.nextReview = nil
        self.masteryLevel = 0.0
        self.isMastered = false
    }
}

// MARK: - クイズモデル
@Model
class Quiz {
    @Attribute(.unique) var id: String
    var wordId: String
    var questionType: QuizType     // クイズタイプ
    var question: String           // 問題
    var options: [String]          // 選択肢（4択）
    var correctAnswer: String      // 正解
    var userAnswer: String?        // ユーザーの回答
    var isCorrect: Bool?           // 正誤
    var createdAt: Date
    var answeredAt: Date?
    
    init(id: String = UUID().uuidString,
         wordId: String,
         questionType: QuizType,
         question: String,
         options: [String],
         correctAnswer: String) {
        self.id = id
        self.wordId = wordId
        self.questionType = questionType
        self.question = question
        self.options = options
        self.correctAnswer = correctAnswer
        self.createdAt = Date()
    }
}

// MARK: - クイズタイプ
enum QuizType: String, Codable, CaseIterable {
    case multipleChoice    // 4択クイズ
    case spelling          // スペリングテスト
    case fillInBlank       // 穴埋め問題
    case listening         // リスニング問題
    
    var displayName: String {
        switch self {
        case .multipleChoice: return "选择题"
        case .spelling: return "拼写题"
        case .fillInBlank: return "填空题"
        case .listening: return "听力题"
        }
    }
}

// MARK: - 日別学習記録
@Model
class DailyRecord {
    @Attribute(.unique) var id: String
    var date: Date             // 日付
    var wordsLearned: Int      // 学習単語数
    var quizTaken: Int         // クイズ受験数
    var quizCorrect: Int       // 正解数
    var wordsReviewed: Int     // 復習単語数
    var timeSpent: TimeInterval // 学習時間（秒）
    
    init(id: String = UUID().uuidString,
         date: Date = Date(),
         wordsLearned: Int = 0,
         quizTaken: Int = 0,
         quizCorrect: Int = 0,
         wordsReviewed: Int = 0,
         timeSpent: TimeInterval = 0) {
        self.id = id
        self.date = date
        self.wordsLearned = wordsLearned
        self.quizTaken = quizTaken
        self.quizCorrect = quizCorrect
        self.wordsReviewed = wordsReviewed
        self.timeSpent = timeSpent
    }
}
