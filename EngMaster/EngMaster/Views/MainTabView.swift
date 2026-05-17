import SwiftUI

// MARK: - メインタブビュー
struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            DailyLearningView()
                .tabItem { Label("每日学习", systemImage: "book.fill") }
                .tag(0)

            LookupView()
                .tabItem { Label("查词", systemImage: "magnifyingglass") }
                .tag(1)
            
            QuizView()
                .tabItem { Label("考试", systemImage: "pencil.and.scribble") }
                .tag(2)
            
            ReviewView()
                .tabItem { Label("错题复习", systemImage: "arrow.counterclockwise") }
                .tag(3)
            
            GrammarView()
                .tabItem { Label("语法讲解", systemImage: "text.book.closed") }
                .tag(4)
            
            StatsView()
                .tabItem { Label("学习统计", systemImage: "chart.bar.fill") }
                .tag(5)
        }
        .frame(minWidth: 900, minHeight: 600)
        .tint(.blue)
        .onAppear { print("📱 MainTabView appeared") }
    }
}
