import SwiftUI
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("🚀 EngMaster 应用启动")
        NSApp.setActivationPolicy(.regular)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 782),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "EngMaster - 英语学习"
        window.isReleasedWhenClosed = false
        window.center()
        window.contentView = NSHostingView(rootView: ContentView())
        window.makeKeyAndOrderFront(nil)
        
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct EngMasterMain {
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.run()
    }
}

struct ContentView: View {
    @State private var isReady = false

    var body: some View {
        Group {
            if !isReady {
                VStack(spacing: 20) {
                    ProgressView()
                        .scaleEffect(2)
                    Text("初始化中...")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    Text("正在加载单词数据库")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .onAppear {
                    Task {
                        await StorageService.shared.configure()
                        isReady = true
                    }
                }
            } else {
                MainTabView()
            }
        }
    }
}
