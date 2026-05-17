import SwiftUI

// MARK: - 学习统计画面
struct StatsView: View {
    @State private var statistics = LearningStatistics()
    @State private var last7DaysRecords: [DailyRecord] = []

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 16) {
                Text("📊 学习统计")
                    .font(.system(size: 28, weight: .bold))

                summaryCardsSection
                chartSection
                detailedStatsSection
                achievementSection
            }
            .padding(16)
        }
        .onAppear { loadStatistics() }
    }

    private var summaryCardsSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                summaryCard(title: "已掌握", value: "\(statistics.masteredWords)", subtitle: "单词", icon: "checkmark.circle.fill", color: .green)
                summaryCard(title: "学习中", value: "\(statistics.learningWords)", subtitle: "单词", icon: "book.fill", color: .blue)
            }
            HStack(spacing: 12) {
                summaryCard(title: "正确率", value: "\(Int(statistics.accuracyRate))%", subtitle: "考试", icon: "target", color: .orange)
                summaryCard(title: "错题", value: "\(statistics.wrongWords)", subtitle: "待复习", icon: "exclamationmark.triangle.fill", color: .red)
            }
        }
    }

    private func summaryCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Image(systemName: icon).font(.title2).foregroundColor(color); Spacer() }
            Text(value).font(.system(size: 28, weight: .bold))
            Text(title).font(.caption).foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private var chartSection: some View {
        VStack(spacing: 12) {
            Text("📈 学习趋势").font(.headline).frame(maxWidth: .infinity, alignment: .leading)

            if last7DaysRecords.isEmpty {
                Text("暂无学习记录\n开始今天的学习吧！")
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 150)
            } else {
                VStack(spacing: 8) {
                    ForEach(last7DaysRecords) { record in
                        dailyRecordRow(record)
                    }
                }.padding()
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private func dailyRecordRow(_ record: DailyRecord) -> some View {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MM/dd"
        let dateStr = dateFormatter.string(from: record.date)
        let maxWords = last7DaysRecords.map { $0.wordsLearned }.max() ?? 1
        let progress = maxWords > 0 ? Double(record.wordsLearned) / Double(maxWords) : 0

        return HStack {
            Text(dateStr).font(.caption).foregroundColor(.secondary).frame(width: 40, alignment: .leading)
            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: 4).fill(Color.blue).frame(width: geometry.size.width * progress)
            }.frame(height: 8)
            Text("\(record.wordsLearned)词").font(.caption).foregroundColor(.blue).frame(width: 40, alignment: .trailing)
        }.frame(height: 20)
    }

    private var detailedStatsSection: some View {
        VStack(spacing: 12) {
            Text("📋 详细统计").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 16) {
                statRow("总词汇量", "\(statistics.totalWords)", "词")
                statRow("已掌握率", "\(Int(statistics.masteryRate))%", "")
                statRow("总考试次数", "\(statistics.totalQuizzes)", "次")
                statRow("正确考试", "\(statistics.correctQuizzes)", "次")
                statRow("待复习错题", "\(statistics.wrongWords)", "词")
            }.padding()
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private func statRow(_ label: String, _ value: String, _ unit: String) -> some View {
        HStack {
            Text(label).foregroundColor(.secondary)
            Spacer()
            Text(value).fontWeight(.bold)
            if !unit.isEmpty { Text(unit).foregroundColor(.secondary) }
        }
    }

    private var achievementSection: some View {
        VStack(spacing: 12) {
            Text("🏆 学习成就").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 12) {
                achievementRow(icon: "star.fill", title: "初学者", description: "完成第一次学习", isUnlocked: statistics.learningWords > 0, color: .yellow)
                achievementRow(icon: "flame.fill", title: "连续学习", description: "连续学习 7 天", isUnlocked: last7DaysRecords.count >= 7, color: .orange)
                achievementRow(icon: "graduationcap.fill", title: "词汇达人", description: "掌握 50 个单词", isUnlocked: statistics.masteredWords >= 50, color: .blue)
                achievementRow(icon: "trophy.fill", title: "考试高手", description: "考试正确率达到 90%", isUnlocked: statistics.accuracyRate >= 90, color: .purple)
            }.padding()
        }
        .padding()
        .background(Color(.windowBackgroundColor).opacity(0.5))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private func achievementRow(icon: String, title: String, description: String, isUnlocked: Bool, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundColor(isUnlocked ? color : .gray.opacity(0.3))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline).fontWeight(.medium).foregroundColor(isUnlocked ? .primary : .gray)
                Text(description).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            if isUnlocked { Image(systemName: "checkmark.circle.fill").foregroundColor(color) }
            else { Image(systemName: "lock.fill").foregroundColor(.gray.opacity(0.3)) }
        }
    }

    private func loadStatistics() {
        Task {
            statistics = await StorageService.shared.getStatistics()
            last7DaysRecords = await StorageService.shared.fetchLast7DaysRecords()
            print("📊 统计加载: 总单词=\(statistics.totalWords), 已掌握=\(statistics.masteredWords)")
        }
    }
}

#Preview { StatsView() }
