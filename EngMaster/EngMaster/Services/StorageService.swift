import Foundation
import SwiftData

// MARK: - ストレージサービス（SwiftData管理）
class StorageService {
    static let shared = StorageService()
    
    private var modelContainer: ModelContainer?
    private var modelContext: ModelContext?
    
    // SwiftData初期化
    func configure() async {
        do {
            let schema = Schema([
                Word.self,
                WordProgress.self,
                Quiz.self,
                DailyRecord.self
            ])
            
            let modelConfiguration = ModelConfiguration(
                isStoredInMemoryOnly: false
            )
            
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
            
            modelContext = ModelContext(modelContainer!)
            modelContext?.autosaveEnabled = true
            
            // 初期データ挿入
            await insertInitialWords()
            
        } catch {
            print("❌ SwiftData初期化エラー: \(error)")
        }
    }
    
    var context: ModelContext? {
        modelContext
    }
    
    // MARK: - 初期データ挿入
    private func insertInitialWords() async {
        guard let context = modelContext else { return }
        
        do {
            let descriptor = FetchDescriptor<Word>()
            let existingCount = try context.fetchCount(descriptor)
            
            if existingCount == 0 {
                let words = WordDatabaseService.shared.initialWords
                for word in words {
                    context.insert(word)
                }
                try context.save()
                print("✅ 初期単語データを挿入しました: \(words.count)語")
            }
        } catch {
            print("❌ 初期データ挿入エラー: \(error)")
        }
    }
    
    // MARK: - 単語の取得
    func fetchWords(limit: Int = 10, offset: Int = 0) async -> [Word] {
        guard let context = modelContext else { return [] }
        
        do {
            let descriptor = FetchDescriptor<Word>(
                sortBy: [SortDescriptor(\.word)]
            )
            var words = try context.fetch(descriptor)
            
            // オフセット適用
            if offset > 0 && offset < words.count {
                words = Array(words[offset...])
            }
            
            // リミット適用
            if limit > 0 && limit < words.count {
                words = Array(words.prefix(limit))
            }
            
            return words
        } catch {
            print("❌ 単語取得エラー: \(error)")
            return []
        }
    }
    
    // MARK: - カテゴリー別単語取得
    func fetchWords(byCategory category: WordCategory) async -> [Word] {
        guard let context = modelContext else { return [] }
        
        do {
            let predicate = #Predicate<Word> { $0.category == category }
            let descriptor = FetchDescriptor<Word>(predicate: predicate)
            return try context.fetch(descriptor)
        } catch {
            print("❌ カテゴリー別単語取得エラー: \(error)")
            return []
        }
    }
    
    // MARK: - 単語進捗の更新
    func updateWordProgress(wordId: String, isCorrect: Bool) async {
        guard let context = modelContext else { return }
        
        do {
            let predicate = #Predicate<WordProgress> { $0.wordId == wordId }
            let descriptor = FetchDescriptor<WordProgress>(predicate: predicate)
            var progress = try context.fetch(descriptor).first
            
            if progress == nil {
                progress = WordProgress(wordId: wordId)
                context.insert(progress!)
            }
            
            progress?.timesViewed += 1
            if isCorrect {
                progress?.timesCorrect += 1
            } else {
                progress?.timesWrong += 1
            }
            
            // 習得度計算
            let total = progress!.timesCorrect + progress!.timesWrong
            if total > 0 {
                progress!.masteryLevel = Double(progress!.timesCorrect) / Double(total)
            }

            progress!.isMastered = progress!.masteryLevel >= 0.9 && progress!.timesCorrect >= 5
            progress!.lastReviewed = Date()

            // 次回復習日（间隔重复）
            let daysInterval = max(1, Int((1 - progress!.masteryLevel) * 7))
            progress!.nextReview = Calendar.current.date(byAdding: .day, value: daysInterval, to: Date())
            
            try context.save()
        } catch {
            print("❌ 進捗更新エラー: \(error)")
        }
    }
    
    // MARK: - 間違えた問題の取得
    func fetchWrongWords() async -> [WordProgress] {
        guard let context = modelContext else { return [] }

        do {
            let predicate = #Predicate<WordProgress> { $0.timesWrong > 0 }
            let descriptor = FetchDescriptor<WordProgress>(
                predicate: predicate,
                sortBy: [SortDescriptor(\.timesWrong, order: .reverse)]
            )
            let progresses = try context.fetch(descriptor)
            
            // 関連する Word を取得
            for progress in progresses {
                if progress.word == nil {
                    let wordId = progress.wordId
                    let wordPredicate = #Predicate<Word> { $0.id == wordId }
                    let wordDescriptor = FetchDescriptor<Word>(predicate: wordPredicate)
                    progress.word = try context.fetch(wordDescriptor).first
                }
            }
            
            return progresses.filter { $0.word != nil }
        } catch {
            print("❌ 間違えた問題取得エラー: \(error)")
            return []
        }
    }
    
    // MARK: - 習得済み単語の取得
    func fetchMasteredWords() async -> [WordProgress] {
        guard let context = modelContext else { return [] }
        
        do {
            let predicate = #Predicate<WordProgress> { $0.isMastered == true }
            let descriptor = FetchDescriptor<WordProgress>(predicate: predicate)
            return try context.fetch(descriptor)
        } catch {
            print("❌ 習得済み単語取得エラー: \(error)")
            return []
        }
    }
    
    // MARK: - 日別記録の保存
    func saveDailyRecord(record: DailyRecord) async {
        guard let context = modelContext else { return }
        
        do {
            // 今日の記録があるか確認
            let startOfDay = Calendar.current.startOfDay(for: Date())
            let predicate = #Predicate<DailyRecord> { $0.date >= startOfDay }
            let descriptor = FetchDescriptor<DailyRecord>(predicate: predicate)
            
            if let existing = try context.fetch(descriptor).first {
                existing.wordsLearned += record.wordsLearned
                existing.quizTaken += record.quizTaken
                existing.quizCorrect += record.quizCorrect
                existing.wordsReviewed += record.wordsReviewed
                existing.timeSpent += record.timeSpent
            } else {
                context.insert(record)
            }
            
            try context.save()
        } catch {
            print("❌ 日別記録保存エラー: \(error)")
        }
    }
    
    // MARK: - 過去7日の記録取得
    func fetchLast7DaysRecords() async -> [DailyRecord] {
        guard let context = modelContext else { return [] }
        
        do {
            let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -6, to: Date())!
            let startOfDay = Calendar.current.startOfDay(for: sevenDaysAgo)
            
            let predicate = #Predicate<DailyRecord> { $0.date >= startOfDay }
            let descriptor = FetchDescriptor<DailyRecord>(
                predicate: predicate,
                sortBy: [SortDescriptor(\.date)]
            )
            
            return try context.fetch(descriptor)
        } catch {
            print("❌ 過去7日記録取得エラー: \(error)")
            return []
        }
    }
    
    // MARK: - 統計情報
    func getStatistics() async -> LearningStatistics {
        guard let context = modelContext else { return LearningStatistics() }
        
        do {
            // 総単語数
            let totalWordsDescriptor = FetchDescriptor<Word>()
            let totalWords = try context.fetchCount(totalWordsDescriptor)
            
            // 習得単語数
            let masteredPredicate = #Predicate<WordProgress> { $0.isMastered == true }
            let masteredDescriptor = FetchDescriptor<WordProgress>(predicate: masteredPredicate)
            let masteredWords = try context.fetchCount(masteredDescriptor)
            
            // 学習中単語数
            let learningPredicate = #Predicate<WordProgress> { $0.timesViewed > 0 && $0.isMastered == false }
            let learningDescriptor = FetchDescriptor<WordProgress>(predicate: learningPredicate)
            let learningWords = try context.fetchCount(learningDescriptor)
            
            // 間違えた問題数
            let wrongDescriptor = FetchDescriptor<WordProgress>(
                predicate: #Predicate<WordProgress> { $0.timesWrong > 0 }
            )
            let wrongWords = try context.fetchCount(wrongDescriptor)
            
            // 総クイズ数
            let totalQuizDescriptor = FetchDescriptor<Quiz>()
            let totalQuizzes = try context.fetchCount(totalQuizDescriptor)
            
            // 正解クイズ数
            let correctQuizPredicate = #Predicate<Quiz> { $0.isCorrect == true }
            let correctQuizDescriptor = FetchDescriptor<Quiz>(predicate: correctQuizPredicate)
            let correctQuizzes = try context.fetchCount(correctQuizDescriptor)
            
            return LearningStatistics(
                totalWords: totalWords,
                masteredWords: masteredWords,
                learningWords: learningWords,
                wrongWords: wrongWords,
                totalQuizzes: totalQuizzes,
                correctQuizzes: correctQuizzes,
                accuracyRate: totalQuizzes > 0 ? Double(correctQuizzes) / Double(totalQuizzes) * 100 : 0
            )
        } catch {
            print("❌ 統計情報取得エラー: \(error)")
            return LearningStatistics()
        }
    }
}

// MARK: - 学習統計
struct LearningStatistics {
    var totalWords: Int = 0
    var masteredWords: Int = 0
    var learningWords: Int = 0
    var wrongWords: Int = 0
    var totalQuizzes: Int = 0
    var correctQuizzes: Int = 0
    var accuracyRate: Double = 0
    
    var masteryRate: Double {
        totalWords > 0 ? Double(masteredWords) / Double(totalWords) * 100 : 0
    }
}
