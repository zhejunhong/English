# EngMaster - 英语学习应用

## 项目状态

✅ **已完成 - 应用正常启动运行**

- macOS 桌面应用（macOS 14+）
- SwiftUI + AppKit 混合架构
- 5 个功能标签页全部可用
- 内置 50+ 单词数据库（商务/办公/开发/语法）
- AI 智能讲解（DashScope 千问 API）

## 技术架构

```
English/EngMaster/
├── Package.swift                     # Swift 包配置（macOS 14+, executable）
├── CLAUDE.md                         # 项目文档
├── EngMaster.app                     # 编译后的应用包
└── EngMaster/
    ├── EngMasterApp.swift            # AppKit 入口 + AppDelegate + ContentView
    ├── Views/
    │   ├── MainTabView.swift         # 主标签页容器（5 个 Tab）
    │   ├── DailyLearningView.swift   # 每日学习（10 单词卡片）
    │   ├── QuizView.swift            # 考试（选择题 + 拼写题）
    │   ├── ReviewView.swift          # 错题复习（卡片/列表模式）
    │   ├── GrammarView.swift         # 语法学习（8 个主题）
    │   └── StatsView.swift           # 学习统计（图表 + 成就）
    ├── Services/
    │   ├── AIService.swift           # DashScope Qwen API 调用
    │   ├── WordDatabase.swift        # 内置单词数据库
    │   └── StorageService.swift      # 数据操作（SwiftData 预留）
    └── Models/
        └── LearningModels.swift      # 数据模型定义
```

## 功能概览

| 标签页 | 功能 | 状态 |
|--------|------|------|
| 📖 每日学习 | 每天 10 个单词，卡片式学习，AI 讲解 | ✅ 完成 |
| ✏️ 考试 | 4 択选择 + 拼写测试，混合模式 | ✅ 完成 |
| 🔄 错题复习 | 卡片/列表模式，标记已掌握 | ✅ 完成 |
| 📚 语法学习 | 8 个主题，AI 自动生成讲解 | ✅ 完成 |
| 📊 学习进步 | 统计面板，学习趋势，成就系统 | ✅ 完成 |

## 学习内容

- **商务英语**: negotiate, revenue, acquisition, merger, compliance 等
- **办公室英语**: deadline, agenda, collaborate, delegate, workflow 等
- **软件开发**: algorithm, refactor, deploy, async, polymorphism 等
- **英语语法**: 时态、虚拟语气、被动语态、定语从句等

## 构建与运行

```bash
# 编译
cd /Users/hongzhejun/English/EngMaster
swift build -c release

# 更新应用包
rm -rf EngMaster.app && mkdir -p EngMaster.app/Contents/MacOS
cp .build/release/EngMaster EngMaster.app/Contents/MacOS/
codesign --force --deep --sign - EngMaster.app

# 运行
open EngMaster.app
```

## AI 配置

从 `~/fanyi/fanyi/.env` 读取 `DASHSCOPE_API_KEY`
基础 URL: `https://dashscope.aliyuncs.com/compatible-mode/v1`
模型: `qwen-plus`

## macOS 适配注意事项

1. `navigationBarTitleDisplayMode` 在 macOS 不可用
2. `topBarTrailing` 在 macOS 不可用
3. `autocapitalization` 改为 `textInputAutocapitalization`
4. TabView 在 macOS 上自动变为侧边栏样式
5. 窗口必须通过 `NSWindow` 显式创建并 `makeKeyAndOrderFront`
