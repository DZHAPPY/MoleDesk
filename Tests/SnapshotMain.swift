import SwiftUI
import AppKit
import Foundation
import UniformTypeIdentifiers

@main
struct SnapshotMain {
    @MainActor
    static func main() throws {
        guard CommandLine.arguments.count >= 3 else {
            fputs("usage: MoleDeskSnapshots <fixtures-dir> <output-dir>\n", stderr)
            exit(2)
        }
        let fixtures = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        _ = NSApplication.shared
        NSApplication.shared.setActivationPolicy(.prohibited)

        func text(_ name: String) throws -> String {
            try String(contentsOf: fixtures.appendingPathComponent(name), encoding: .utf8)
        }
        func decode<T: Decodable>(_ type: T.Type, _ name: String) throws -> T {
            try JSONDecoder().decode(type, from: Data(try text(name).utf8))
        }
        func result(_ raw: String, arguments: [String]) -> CommandResult {
            CommandResult(
                arguments: arguments,
                standardOutput: raw,
                standardError: "",
                exitCode: 0,
                startedAt: Date(),
                duration: 13.2,
                timedOut: false
            )
        }

        let model = AppModel()
        model.engine = EngineInfo(executablePath: "/opt/homebrew/bin/mole", version: "1.78.0", origin: .localInstall)
        model.bootstrapDone = true
        model.status = try decode(StatusSnapshot.self, "status.json")
        model.statusUpdated = Date()
        model.history = try decode(HistoryReport.self, "history.json")
        model.historyLoaded = true
        model.cleanState.preview = result(try text("clean-dry-run.txt"), arguments: ["clean", "--dry-run"])
        model.cleanState.previewAt = Date()
        model.optimizeState.preview = result(try text("optimize-dry-run.txt"), arguments: ["optimize", "--dry-run"])
        model.optimizeState.previewAt = Date()
        let report = try decode(AnalyzeReport.self, "analyze.json")
        model.analyzeState = AnalyzeState(
            path: report.path ?? "/Users/demo/Downloads",
            report: report,
            isLoading: false,
            error: nil,
            notice: nil,
            lastScan: Date()
        )
        // Eligibility checks that the bundle exists. Point the demo fixtures at
        // disposable empty directories so the rendered "ready to uninstall"
        // state matches production, without inventing a real /Applications app.
        let fixtureAppsRoot = "/tmp/moledesk-snapshot-apps"
        let seededApps = try decode([InstalledApp].self, "apps.json")
        for app in seededApps {
            let bundle = "\(fixtureAppsRoot)/\(app.displayName).app"
            let contents = "\(bundle)/Contents"
            let macOS = "\(contents)/MacOS"
            try? FileManager.default.createDirectory(atPath: macOS, withIntermediateDirectories: true)
            let plist: [String: Any] = [
                "CFBundleIdentifier": app.bundleID ?? "com.example.demo",
                "CFBundleName": app.displayName,
                "CFBundleExecutable": "FixtureApp",
                "CFBundlePackageType": "APPL",
                "CFBundleShortVersionString": "1.0",
                "CFBundleVersion": "1"
            ]
            if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                try? data.write(to: URL(fileURLWithPath: "\(contents)/Info.plist"))
            }
            let stub = "\(macOS)/FixtureApp"
            try? "#!/bin/bash\nexit 0\n".write(toFile: stub, atomically: true, encoding: .utf8)
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stub)
        }
        model.uninstallState.apps = seededApps.map { app in
            InstalledApp(
                name: app.name,
                bundleID: app.bundleID,
                source: app.source,
                uninstallName: app.uninstallName,
                path: "\(fixtureAppsRoot)/\(app.displayName).app",
                size: app.size
            )
        }
        model.uninstallState.appsLoaded = true

        func capture<V: View>(_ view: V, name: String, size: NSSize = NSSize(width: 1240, height: 800)) throws {
            let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height).preferredColorScheme(.light))
            host.frame = NSRect(origin: .zero, size: size)
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: size),
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.isOpaque = true
            window.backgroundColor = .white
            window.contentView = host
            // Keep the validation window offscreen: no user desktop window is
            // shown or brought to the front while snapshots are rendered.
            window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
            window.orderBack(nil)
            host.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
            host.layoutSubtreeIfNeeded()
            host.displayIfNeeded()
            guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
                fputs("could not create bitmap for \(name)\n", stderr)
                exit(3)
            }
            host.cacheDisplay(in: host.bounds, to: rep)
            guard let data = rep.representation(using: .png, properties: [:]) else {
                fputs("could not encode \(name)\n", stderr)
                exit(4)
            }
            try data.write(to: output.appendingPathComponent(name))
            window.orderOut(nil)
            print("wrote \(name) \(rep.pixelsWide)x\(rep.pixelsHigh)")
        }

        if ProcessInfo.processInfo.environment["MOLEDESK_SNAPSHOT_DEBUG"] == "1" {
            let minimalSidebar = HStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    Color(hex: "#123D31")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("MoleDesk DEBUG")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.leading, 20)
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles").foregroundStyle(.white)
                            Text("菜单文字").foregroundStyle(.white)
                        }
                        .padding(.horizontal, 20)
                        Spacer()
                    }
                    .frame(width: 226, alignment: .leading)
                }
                .frame(width: 226, height: 800)
                Text("主内容").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            try capture(minimalSidebar, name: "00-sidebar-debug.png")
        }

        let pages: [(SidebarSection, String)] = [
            (.overview, "01-overview.png"),
            (.clean, "02-clean.png"),
            (.analyze, "03-analyze.png"),
            (.optimize, "04-optimize.png"),
            (.history, "05-history.png"),
            (.tools, "06-tools.png")
        ]

        for (section, name) in pages {
            model.section = section
            let view = RootView(autoStart: false)
                .environmentObject(model)
            try capture(view, name: name)
        }

        // Intro state shown before the first preview is requested.
        model.cleanState = OperationState()
        model.section = .clean
        try capture(RootView(autoStart: false).environmentObject(model), name: "07-clean-intro.png")

        // Tool preview sheet with the installer fixture.
        model.toolStates[.installer] = OperationState(
            preview: result(try text("installer-dry-run.txt"), arguments: ["installer", "--dry-run"]),
            previewAt: Date()
        )
        model.section = .tools
        try capture(
            ToolPreviewSheet(action: .installer, autoRun: false).environmentObject(model),
            name: "08-tool-preview.png",
            size: NSSize(width: 840, height: 660)
        )

        // Uninstall sheet with a selected app and a non-mutating preview.
        if let app = model.uninstallState.apps.first {
            model.selectAppForUninstall(app)
            model.uninstallState.preview = result(
                try text("uninstall-preview.txt"),
                arguments: ["uninstall", "--dry-run", "--keep-data", app.invocationName]
            )
            model.uninstallState.previewAt = Date()
            model.uninstallState.previewName = app.displayName
        }
        try capture(
            UninstallerSheet(autoLoad: false).environmentObject(model),
            name: "09-uninstaller.png",
            size: NSSize(width: 960, height: 660)
        )

        // In-app uninstall: running, success, and a safe stop on an admin prompt.
        let uninstallApp = model.uninstallState.selectedApp
        let uninstallRaw = try text("uninstall-preview.txt")
        let demoPlan = [
            "将移除的文件：",
            "✓ /Applications/Demo App.app",
            "",
            "已确认卸载 1 个应用（约 128.5MB） · 已由你在应用内确认",
            "正在卸载 Demo App…",
            "已移除 1 个应用 · 128.5MB：Demo App",
            "卸载完成"
        ].joined(separator: "\n")
        model.uninstallExecution = UninstallExecutionState(
            appName: "Demo App",
            appPath: uninstallApp?.path,
            appID: uninstallApp?.id ?? "demo",
            startedAt: Date(),
            rawOutput: uninstallRaw,
            logText: "将移除的文件：\n✓ /Applications/Demo App.app\n\n已确认卸载 1 个应用（约 128.5MB） · 已由你在应用内确认",
            stage: "Mole 正在移除应用与关联文件…"
        )
        try capture(
            UninstallerSheet(autoLoad: false).environmentObject(model),
            name: "10-uninstall-running.png",
            size: NSSize(width: 960, height: 660)
        )
        model.uninstallExecution = UninstallExecutionState(
            appName: "Demo App",
            appPath: uninstallApp?.path,
            appID: uninstallApp?.id ?? "demo",
            startedAt: Date(),
            rawOutput: uninstallRaw,
            logText: demoPlan,
            stage: "",
            outcome: UninstallRunOutcome(
                exitCode: 0,
                rawOutput: uninstallRaw,
                timedOut: false,
                didConfirm: true,
                blockedByAdmin: false,
                duration: 1.8,
                launchError: nil
            ),
            finishedAt: Date(),
            succeeded: true
        )
        try capture(
            UninstallerSheet(autoLoad: false).environmentObject(model),
            name: "11-uninstall-success.png",
            size: NSSize(width: 960, height: 660)
        )
        let adminRaw = "Files to be removed:\n  ✓ /Applications/Demo App.app\n\nRemove 1 app, 128.5MB  Enter confirm, ESC cancel: \nAdmin required to uninstall selected apps\nPassword: ^C"
        model.uninstallExecution = UninstallExecutionState(
            appName: "Demo App",
            appPath: uninstallApp?.path,
            appID: uninstallApp?.id ?? "demo",
            startedAt: Date(),
            rawOutput: adminRaw,
            logText: "将移除的文件：\n✓ /Applications/Demo App.app\n\n已确认卸载 1 个应用（约 128.5MB） · 已由你在应用内确认\n卸载所选应用需要管理员权限\n密码：（已中断）",
            stage: "",
            outcome: UninstallRunOutcome(
                exitCode: 15,
                rawOutput: adminRaw,
                timedOut: false,
                didConfirm: true,
                blockedByAdmin: true,
                duration: 2.6,
                launchError: nil
            ),
            finishedAt: Date(),
            succeeded: false
        )
        try capture(
            UninstallerSheet(autoLoad: false).environmentObject(model),
            name: "12-uninstall-admin-stop.png",
            size: NSSize(width: 960, height: 660)
        )
        model.uninstallExecution = nil
    }
}
