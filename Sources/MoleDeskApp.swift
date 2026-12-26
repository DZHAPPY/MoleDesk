import SwiftUI
import AppKit

@main
struct MoleDeskApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .background(WindowConfigurator())
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1240, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("前往") {
                Button("总览") { model.section = .overview }
                    .keyboardShortcut("1", modifiers: .command)
                Button("智能清理") { model.section = .clean }
                    .keyboardShortcut("2", modifiers: .command)
                Button("空间分析") { model.section = .analyze }
                    .keyboardShortcut("3", modifiers: .command)
                Button("优化维护") { model.section = .optimize }
                    .keyboardShortcut("4", modifiers: .command)
                Button("活动记录") { model.section = .history }
                    .keyboardShortcut("5", modifiers: .command)
                Button("更多工具") { model.section = .tools }
                    .keyboardShortcut("6", modifiers: .command)
            }
            CommandGroup(after: .sidebar) {
                Divider()
                Button("刷新状态") {
                    Task { await model.refreshStatus(showLoading: true) }
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }
    }
}

private struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            configure(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            configure(nsView.window)
        }
    }

    private func configure(_ window: NSWindow?) {
        guard let window else { return }
        window.title = "MoleDesk"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.backgroundColor = NSColor(Color.mdCanvas)
        window.minSize = NSSize(width: 1060, height: 700)
        window.tabbingMode = .disallowed
        window.setFrameAutosaveName("MoleDesk.MainWindow")
    }
}
