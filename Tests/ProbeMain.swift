import Foundation
import AppKit
import SwiftUI

/// Read-only integration probe. It is built into a separate LSUIElement app
/// and launched through LaunchServices so that its child processes run in the
/// same normal desktop context as MoleDesk (without the developer shell's
/// sandbox). It never invokes a real clean, optimize, uninstall, or delete.
@main
struct ProbeMain {
    @MainActor
    static func main() async {
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().path
        let root = projectRoot + "/build"
        let runtime = root + "/runtime"
        let reportURL = URL(fileURLWithPath: root + "/runtime-probe.json")
        try? FileManager.default.createDirectory(atPath: runtime, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(atPath: reportURL.path)

        func save(_ text: String, as name: String) {
            try? text.write(toFile: runtime + "/" + name, atomically: true, encoding: .utf8)
        }
        func describeResult(_ result: CommandResult?, action: MoleAction) -> [String: Any] {
            guard let result else { return ["present": false] }
            let cleanText = MDText.normalizedOutput(result)
            let doc = PreviewParser.parse(result, action: action)
            let name = action.rawValue
            save(result.standardOutput, as: "\(name).stdout.txt")
            if !result.standardError.isEmpty { save(result.standardError, as: "\(name).stderr.txt") }
            return [
                "present": true,
                "exitCode": Int(result.exitCode),
                "timedOut": result.timedOut,
                "duration": result.duration,
                "outputCharacters": cleanText.count,
                "headline": doc.headline,
                "sectionCount": doc.sections.count,
                "rowCount": doc.rowCount,
                "notes": doc.notes
            ]
        }

        var report: [String: Any] = [:]
        let model = AppModel()
        let startTime = Date()
        await model.start()
        report["bootstrapSeconds"] = Date().timeIntervalSince(startTime)
        report["bootstrapDone"] = model.bootstrapDone
        report["bootstrapError"] = model.bootstrapError ?? NSNull()
        report["engine"] = model.engine.map { [
            "path": $0.executablePath,
            "version": $0.version,
            "origin": $0.origin.label
        ] } ?? [:]
        report["statusPresent"] = model.status != nil
        report["statusError"] = model.statusError ?? NSNull()
        report["statusNotice"] = model.statusNotice ?? NSNull()
        if let status = model.status {
            report["status"] = [
                "host": status.host ?? "",
                "healthScore": status.healthScore ?? -1,
                "cpuUsage": status.cpu?.usage ?? -1,
                "memoryUsedPercent": status.memoryUsedPercent ?? -1,
                "diskUsedPercent": status.diskUsedPercent ?? -1,
                "diskFree": MDFormat.bytes(status.diskFreeBytes),
                "downloadSpeed": status.downloadSpeed,
                "activeIP": status.activeIP ?? "",
                "model": status.modelTitle,
                "uptime": status.uptime ?? ""
            ]
        }
        report["historyCount"] = model.history?.sessionItems.count ?? -1
        report["historyDeletionCount"] = model.history?.deletionItems.count ?? -1
        report["historyError"] = model.historyError ?? NSNull()

        let analyzePath = projectRoot
        await model.scanAnalyze(path: analyzePath)
        report["analyze"] = [
            "loading": model.analyzeState.isLoading,
            "error": model.analyzeState.error ?? NSNull(),
            "scanStatus": model.analyzeState.report?.scanStatus ?? "",
            "entryCount": model.analyzeState.report?.sortedEntries.count ?? -1,
            "totalSize": model.analyzeState.report?.totalSize ?? -1,
            "durationMS": model.analyzeState.report?.durationMS ?? -1
        ]
        if let reportValue = model.analyzeState.report {
            save(String(describing: reportValue), as: "analyze-description.txt")
        }

        var previews: [String: Any] = [:]
        for action in [MoleAction.clean, .optimize, .installer, .slim, .purge] {
            await model.preview(action)
            previews[action.rawValue] = describeResult(model.state(for: action).preview, action: action)
        }
        report["previews"] = previews

        await model.loadInstalledApps(force: true)
        report["appsCount"] = model.uninstallState.apps.count
        report["appsError"] = model.uninstallState.appsError ?? NSNull()
        report["appsFirstThree"] = model.uninstallState.apps.prefix(3).map { "\($0.displayName) [\($0.sourceTitle), \($0.size ?? "")]" }

        if let app = model.uninstallState.apps.first(where: { !($0.path ?? "").hasPrefix("/System/") && !$0.invocationName.isEmpty }) {
            model.selectAppForUninstall(app)
            await model.previewUninstall()
            report["uninstallPreview"] = [
                "app": app.displayName,
                "exitCode": Int(model.uninstallState.preview?.exitCode ?? -1),
                "previewError": model.uninstallState.previewError ?? NSNull(),
                "output": model.uninstallState.preview.map { MDText.normalizedOutput($0) } ?? ""
            ]
        }

        // Render real-model snapshots offscreen for visual verification. These
        // stay in the local build directory and are not part of the app.
        let snapshotDir = root + "/live-snapshots"
        try? FileManager.default.createDirectory(atPath: snapshotDir, withIntermediateDirectories: true)
        func capture<V: View>(_ view: V, name: String, size: NSSize = NSSize(width: 1240, height: 800)) {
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
            window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
            window.orderBack(nil)
            host.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            host.layoutSubtreeIfNeeded()
            host.displayIfNeeded()
            if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: rep)
                if let data = rep.representation(using: .png, properties: [:]) {
                    try? data.write(to: URL(fileURLWithPath: snapshotDir + "/" + name))
                }
            }
            window.orderOut(nil)
        }

        for section in SidebarSection.allCases {
            model.section = section
            capture(
                RootView(autoStart: false).environmentObject(model),
                name: "live-\(section.rawValue).png"
            )
        }
        model.section = .tools
        if model.state(for: .slim).preview != nil {
            capture(
                ToolPreviewSheet(action: .slim, autoRun: false).environmentObject(model),
                name: "live-tool-slim.png",
                size: NSSize(width: 840, height: 660)
            )
        }
        capture(
            UninstallerSheet(autoLoad: false).environmentObject(model),
            name: "live-uninstaller.png",
            size: NSSize(width: 960, height: 660)
        )

        report["finishedAt"] = ISO8601DateFormatter().string(from: Date())
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: reportURL)
        } catch {
            try? "probe write error: \(error)".write(toFile: root + "/runtime-probe-error.txt", atomically: true, encoding: .utf8)
        }
        exit(0)
    }
}
