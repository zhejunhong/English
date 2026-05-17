import SwiftUI

// MARK: - 测试画面
struct QuizView: View {
    @State private var quizQuestions: [QuizQuestionData] = []
    @State private var currentQuestionIndex = 0
    @State private var selectedAnswer: String?
    @State private var isAnswered = false
    @State private var correctCount = 0
    @State private var showResult = false
    @State private var quizMode: QuizMode = .multipleChoice
    @State private var startTime = Date()
    @State private var spellingInput = ""
    @State private var showExplanation = false
    @State private var todayWords: [Word] = []
    @State private var wrongWordsList: [Word] = []
    @State private var isLoadingWords = false

    enum QuizMode: String, CaseIterable {
        case multipleChoice = "选择题"
        case spelling = "拼写题"
        case mixed = "混合模式"
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 16) {
                Text("✏️ 考试")
                    .font(.system(size: 28, weight: .bold))

                // 模式选择
                Picker("考试模式", selection: $quizMode) {
                    ForEach(QuizMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())

                if showResult {
                    resultSection
                } else if isLoadingWords {
                    ProgressView("准备题目中...")
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if quizQuestions.isEmpty {
                    startQuizSection
                } else if currentQuestionIndex < quizQuestions.count {
                    if quizQuestions[currentQuestionIndex].type == .spelling {
                        spellingQuestionSection
                    } else {
                        multipleChoiceQuestionSection
                    }
                    navigationSection
                    progressSection
                }
            }
            .padding(16)
        }
        .onAppear {
            startTime = Date()
            loadQuizWords()
        }
    }

    // MARK: - 加载考试单词（只从今日学习+错题中出）
    private func loadQuizWords() {
        todayWords = WordDatabaseService.shared.getTodaysWords(count: 10)
        Task {
            let wrongProgress = await StorageService.shared.fetchWrongWords()
            wrongWordsList = wrongProgress.compactMap { $0.word }
        }
    }

    private var startQuizSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "pencil.and.scribble")
                .font(.system(size: 56))
                .foregroundColor(.blue)
            Text("准备好考试了吗？")
                .font(.system(size: 24, weight: .bold))
            Text("每次考试 10 道题\n从今日所学和错题中抽取")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: startQuiz) {
                Text("开始考试")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(LinearGradient(colors: [.blue, .green], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(12)
            }
            .padding(.horizontal, 40)
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }

    private var multipleChoiceQuestionSection: some View {
        let question = quizQuestions[currentQuestionIndex]
        return VStack(spacing: 16) {
            HStack {
                Text("问题 \(currentQuestionIndex + 1)/\(quizQuestions.count)")
                    .font(.headline)
                Spacer()
                Text(question.type.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            VStack(spacing: 12) {
                Text("🤔 请选择正确的英文翻译")
                    .font(.system(size: 20, weight: .bold))
                Text(question.question)
                    .font(.system(size: 22))
                    .foregroundColor(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.blue.opacity(0.05))
            .cornerRadius(12)

            VStack(spacing: 12) {
                ForEach(question.options.indices, id: \.self) { index in
                    let option = question.options[index]
                    let isSelected = selectedAnswer == option
                    let isCorrect = option == question.correctAnswer

                    Button(action: {
                        if !isAnswered {
                            selectedAnswer = option
                            submitAnswer(isCorrect: isCorrect, wordId: question.wordId)
                        }
                    }) {
                        HStack {
                            Text(String(UnicodeScalar(65 + index)!))
                                .font(.headline)
                                .fontWeight(.bold)
                                .frame(width: 30, height: 30)
                                .background(isSelected ? (isCorrect ? Color.green : Color.red) : Color.gray.opacity(0.2))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(8)
                            Text(option)
                                .font(.system(size: 18))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if isAnswered {
                                if isCorrect { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                                else if isSelected { Image(systemName: "xmark.circle.fill").foregroundColor(.red) }
                            }
                        }
                        .padding()
                        .background(isSelected ? (isCorrect ? Color.green.opacity(0.1) : Color.red.opacity(0.1)) : Color(.windowBackgroundColor).opacity(0.5))
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(isSelected ? (isCorrect ? Color.green : Color.red) : Color.gray.opacity(0.3), lineWidth: 2))
                    }
                    .disabled(isAnswered)
                }
            }

            if isAnswered && !showExplanation {
                Button(action: { showExplanation = true }) {
                    HStack { Image(systemName: "lightbulb.fill"); Text("查看解析") }
                        .font(.body).fontWeight(.medium).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.orange).cornerRadius(12)
                }
            }
            if showExplanation {
                VStack(alignment: .leading, spacing: 8) {
                    Text("💡 解析").font(.headline)
                    Text(question.explanation).foregroundColor(.secondary)
                }
                .padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.05)).cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }

    private var spellingQuestionSection: some View {
        let question = quizQuestions[currentQuestionIndex]
        return VStack(spacing: 16) {
            Text("问题 \(currentQuestionIndex + 1)/\(quizQuestions.count)").font(.headline)
            Text(question.question).font(.system(size: 22, weight: .bold)).padding()
            TextField("请输入英文单词", text: $spellingInput)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .font(.system(size: 20))
                .disableAutocorrection(true)
                .padding()
            if isAnswered {
                let isCorrect = normalizedSpelling(spellingInput) == normalizedSpelling(question.correctAnswer)
                Text(isCorrect ? "✅ 正确！" : "❌ 错误！正确答案: \(question.correctAnswer)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(isCorrect ? .green : .red)
                    .padding()
            }
            Button(action: {
                if !isAnswered {
                    let isCorrect = normalizedSpelling(spellingInput) == normalizedSpelling(question.correctAnswer)
                    submitAnswer(isCorrect: isCorrect, wordId: question.wordId)
                }
            }) {
                Text(isAnswered ? "即将进入下一题..." : "确认")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isAnswered ? Color.blue : Color.green)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }

    private var navigationSection: some View {
        HStack(spacing: 30) {
            Button(action: { if currentQuestionIndex > 0 { currentQuestionIndex -= 1; resetQuestionState() } }) {
                Image(systemName: "arrow.left.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(currentQuestionIndex > 0 ? .blue : .gray.opacity(0.3))
            }.disabled(currentQuestionIndex == 0)
            Spacer()
            Button(action: {
                if currentQuestionIndex < quizQuestions.count - 1 { currentQuestionIndex += 1; resetQuestionState() }
                else { showResult = true; saveDailyRecord() }
            }) {
                Image(systemName: currentQuestionIndex < quizQuestions.count - 1 ? "arrow.right.circle.fill" : "flag.checkered.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.blue)
            }
        }
    }

    private var progressSection: some View {
        let total = quizQuestions.count
        let current = currentQuestionIndex + 1
        
        return VStack(spacing: 8) {
            if total > 0 {
                ProgressView(value: Double(current), total: Double(total))
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                HStack {
                    Label("正确: \(correctCount)", systemImage: "checkmark.circle.fill").foregroundColor(.green)
                    Spacer()
                    Label("错误: \(current - correctCount)", systemImage: "xmark.circle.fill").foregroundColor(.red)
                }.font(.caption)
            }
        }
    }

    private var resultSection: some View {
        let percentage = quizQuestions.count > 0 ? Double(correctCount) / Double(quizQuestions.count) * 100 : 0
        return VStack(spacing: 16) {
            VStack(spacing: 12) {
                Text(percentage >= 80 ? "🎉 太棒了！" : percentage >= 60 ? "👍 不错！" : "💪 继续努力！")
                    .font(.system(size: 28, weight: .bold))
                Text("\(Int(percentage))分")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundColor(percentage >= 60 ? .green : .orange)
                Text("答对 \(correctCount)/\(quizQuestions.count) 题")
                    .font(.system(size: 18))
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.windowBackgroundColor).opacity(0.5))
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
            HStack(spacing: 20) {
                Button(action: startQuiz) {
                    Text("重新开始")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                }
            }
        }
    }

    private func startQuiz() {
        // 从今日学习单词和错题中抽取
        var quizPool: [Word] = []
        quizPool.append(contentsOf: todayWords)
        quizPool.append(contentsOf: wrongWordsList.filter { w in !quizPool.contains(where: { $0.id == w.id }) })
        
        // 如果不够10个，从全部单词库补充
        if quizPool.count < 10 {
            let allWords = WordDatabaseService.shared.initialWords
            let extra = allWords.filter { w in !quizPool.contains(where: { $0.id == w.id }) }.shuffled().prefix(10 - quizPool.count)
            quizPool.append(contentsOf: extra)
        }
        
        let selectedWords = quizPool.shuffled().prefix(10)
        
        quizQuestions = selectedWords.map { word in
            let isSpelling = quizMode == .spelling || (quizMode == .mixed && Bool.random())
            let options = isSpelling ? [] : generateOptions(for: word)
            return QuizQuestionData(
                wordId: word.id, word: word.word,
                type: isSpelling ? .spelling : .multipleChoice,
                question: isSpelling ? "请拼写: \(word.meanings.first ?? "这个词")" : "\(word.meanings.first ?? "") 对应的英文是？",
                options: options,
                correctAnswer: word.word,
                explanation: "\(word.word) - \(word.meanings.joined(separator: "、"))\n记忆: \(word.memoryTips)"
            )
        }
        currentQuestionIndex = 0
        correctCount = 0
        showResult = false
        showExplanation = false
        selectedAnswer = nil
        spellingInput = ""
        isAnswered = false
    }

    private func generateOptions(for word: Word) -> [String] {
        var options = [word.word]
        let allWords = WordDatabaseService.shared.initialWords
        let otherWords = allWords.filter { $0.id != word.id }.shuffled().prefix(3)
        options.append(contentsOf: otherWords.map { $0.word })
        return options.shuffled()
    }

    private func resetQuestionState() {
        selectedAnswer = nil
        isAnswered = false
        showExplanation = false
        spellingInput = ""
    }

    private func submitAnswer(isCorrect: Bool, wordId: String) {
        guard !isAnswered else { return }

        isAnswered = true
        if isCorrect { correctCount += 1 }

        Task {
            await StorageService.shared.updateWordProgress(wordId: wordId, isCorrect: isCorrect)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            advanceAfterSubmittedAnswer()
        }
    }

    private func advanceAfterSubmittedAnswer() {
        guard isAnswered else { return }

        if currentQuestionIndex < quizQuestions.count - 1 {
            currentQuestionIndex += 1
            resetQuestionState()
        } else {
            showResult = true
            saveDailyRecord()
        }
    }

    private func normalizedSpelling(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func saveDailyRecord() {
        let record = DailyRecord(quizTaken: quizQuestions.count, quizCorrect: correctCount, timeSpent: Date().timeIntervalSince(startTime))
        Task { await StorageService.shared.saveDailyRecord(record: record) }
    }
}

struct QuizQuestionData {
    let wordId: String, word: String
    let type: QuestionType
    let question: String, options: [String], correctAnswer: String, explanation: String
}
enum QuestionType: String { case multipleChoice = "选择题", spelling = "拼写题" }

#Preview { QuizView() }
