import SwiftUI
import AVFoundation

// MARK: - 错题复习画面
struct ReviewView: View {
    @State private var wrongWords: [WrongWordData] = []
    @State private var currentReviewIndex = 0
    @State private var showAnswer = false
    @State private var reviewMode: ReviewMode = .card
    @State private var speechSynthesizer = AVSpeechSynthesizer()
    @State private var isLoading = false

    enum ReviewMode: String, CaseIterable {
        case card = "卡片模式"
        case list = "列表模式"
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 16) {
                HStack {
                    Text("🔄 错题复习")
                        .font(.system(size: 28, weight: .bold))
                    Spacer()
                    Text("共 \(wrongWords.count) 词")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Picker("复习模式", selection: $reviewMode) {
                    ForEach(ReviewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())

                if isLoading {
                    ProgressView("加载错题中...")
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if wrongWords.isEmpty {
                    emptyStateView
                } else if reviewMode == .card {
                    cardReviewSection
                } else {
                    listReviewSection
                }
            }
            .padding(16)
        }
        .onAppear { loadWrongWords() }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundColor(.green)
            Text("太棒了！")
                .font(.system(size: 24, weight: .bold))
            Text("你还没有错题\n继续保持！")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .font(.system(size: 16))
        }
        .padding()
        .frame(maxWidth: .infinity, minHeight: 300)
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }

    private var cardReviewSection: some View {
        guard currentReviewIndex < wrongWords.count else { return AnyView(EmptyView()) }
        let wordData = wrongWords[currentReviewIndex]

        return AnyView(
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    HStack {
                        Label("错误 \(wordData.wrongCount) 次", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(8)
                        Spacer()
                        Text(wordData.word.category.displayName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(wordData.word.word)
                            .font(.system(size: 32, weight: .bold))
                        
                        Button(action: { speak(word: wordData.word.word) }) {
                            Image(systemName: "speaker.fill")
                                .font(.system(size: 24))
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }

                    HStack(spacing: 8) {
                        Text(wordData.word.phonetic)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                        Text("近似拼读: \(PronunciationGuide.approximatePinyin(from: wordData.word.phonetic))")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.08))
                            .foregroundColor(.blue)
                            .cornerRadius(6)
                    }

                    Divider()

                    if showAnswer {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("📖 中文意思").font(.headline)
                            ForEach(wordData.word.meanings.indices, id: \.self) { i in
                                HStack {
                                    Text("\(i + 1).").foregroundColor(.blue)
                                    Text(wordData.word.meanings[i])
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.green.opacity(0.05))
                        .cornerRadius(12)

                        if !wordData.word.example.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("💬 \(wordData.word.example)")
                                Text(wordData.word.exampleTranslation).foregroundColor(.secondary)
                            }
                            .font(.system(size: 15))
                        }
                        if !wordData.word.memoryTips.isEmpty {
                            Text("🧠 \(wordData.word.memoryTips)")
                                .font(.system(size: 15))
                                .foregroundColor(.purple)
                                .padding()
                                .background(Color.purple.opacity(0.05))
                                .cornerRadius(12)
                        }
                    } else {
                        Button(action: { showAnswer = true }) {
                            Text("查看答案")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(12)
                        }
                    }
                }
                .padding()
                .background(Color(.windowBackgroundColor).opacity(0.5))
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)

                HStack(spacing: 30) {
                    Button(action: { if currentReviewIndex > 0 { currentReviewIndex -= 1; showAnswer = false } }) {
                        Image(systemName: "arrow.left.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(currentReviewIndex > 0 ? .blue : .gray.opacity(0.3))
                    }.disabled(currentReviewIndex == 0)
                    Text("\(currentReviewIndex + 1) / \(wrongWords.count)")
                        .font(.system(size: 20, weight: .bold))
                    Button(action: { if currentReviewIndex < wrongWords.count - 1 { currentReviewIndex += 1; showAnswer = false } }) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(currentReviewIndex < wrongWords.count - 1 ? .blue : .gray.opacity(0.3))
                    }.disabled(currentReviewIndex >= wrongWords.count - 1)
                }
            }
        )
    }

    private var listReviewSection: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(wrongWords.indices, id: \.self) { index in
                    let wordData = wrongWords[index]
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text(wordData.word.word).font(.system(size: 18, weight: .bold))
                                    
                                    Button(action: { speak(word: wordData.word.word) }) {
                                        Image(systemName: "speaker.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.blue)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                
                                Text(wordData.word.meanings.joined(separator: "、"))
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("错 \(wordData.wrongCount) 次").font(.caption).foregroundColor(.red)
                                Text(wordData.word.category.displayName).font(.caption2).foregroundColor(.gray)
                            }
                        }
                        if !wordData.word.example.isEmpty {
                            Text(wordData.word.example).font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color(.windowBackgroundColor).opacity(0.5))
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                }
            }
        }
    }

    private func loadWrongWords() {
        isLoading = true
        Task {
            let wrongProgress = await StorageService.shared.fetchWrongWords()
            await MainActor.run {
                if wrongProgress.isEmpty {
                    wrongWords = []
                } else {
                    wrongWords = wrongProgress.map { progress in
                        WrongWordData(word: progress.word!, wrongCount: progress.timesWrong)
                    }
                }
                isLoading = false
            }
        }
    }

    private func speak(word: String) {
        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5
        speechSynthesizer.speak(utterance)
    }
}

struct WrongWordData: Identifiable {
    var id: String { word.id }
    let word: Word
    var wrongCount: Int
}

#Preview { ReviewView() }
