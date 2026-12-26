import Foundation

/// End-to-end uninstall test using real Mole 1.78.0 on a disposable app bundle
/// created by this probe. It never targets any pre-existing application.
@main
struct RealUninstallProbeMain {
    @MainActor
    static func main() async {
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().path
        let root = projectRoot + "/build"
        let reportURL = URL(fileURLWithPath: root + "/real-uninstall-probe.json")
        let token = "MoleDesk Uninstall Test 20261226"
        let bundleID = "com.moledesk.uninstall-probe.20261226"
        let appURL = URL(fileURLWithPath: "/Applications/\(token).app")
        let fm = FileManager.default
        let trash = fm.homeDirectoryForCurrentUser.appendingPathComponent(".Trash", isDirectory: true)

        func isOurBundle(_ url: URL) -> Bool {
            let plist = url.appendingPathComponent("Contents/Info.plist")
            guard let data = try? Data(contentsOf: plist),
                  let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
                  let dictionary = object as? [String: Any] else { return false }
            return (dictionary["CFBundleIdentifier"] as? String) == bundleID
        }

        func cleanupTestArtifacts() {
            if isOurBundle(appURL) {
                try? fm.removeItem(at: appURL)
            }
            if let trashItems = try? fm.contentsOfDirectory(at: trash, includingPropertiesForKeys: nil, options: []) {
                for item in trashItems where item.lastPathComponent.contains(token) {
                    try? fm.removeItem(at: item)
                }
            }
        }

        try? fm.createDirectory(atPath: root, withIntermediateDirectories: true)
        try? fm.removeItem(at: reportURL)
        if fm.fileExists(atPath: appURL.path) {
            guard isOurBundle(appURL) else {
                try? "Refusing: a non-probe app already exists at \(appURL.path)\n".write(toFile: root + "/real-uninstall-probe-error.txt", atomically: true, encoding: .utf8)
                exit(9)
            }
            try? fm.removeItem(at: appURL)
        }
        // Remove only a stale test bundle from a prior interrupted probe.
        if let trashItems = try? fm.contentsOfDirectory(at: trash, includingPropertiesForKeys: nil, options: []) {
            for item in trashItems where item.lastPathComponent.contains(token) { try? fm.removeItem(at: item) }
        }

        let contents = appURL.appendingPathComponent("Contents", isDirectory: true)
        let macOS = contents.appendingPathComponent("MacOS", isDirectory: true)
        do {
            try fm.createDirectory(at: macOS, withIntermediateDirectories: true)
            let plist: [String: Any] = [
                "CFBundleIdentifier": bundleID,
                "CFBundleName": token,
                "CFBundleDisplayName": token,
                "CFBundleExecutable": "MoleDeskUninstallTest",
                "CFBundlePackageType": "APPL",
                "CFBundleShortVersionString": "1.0",
                "CFBundleVersion": "1",
                "CFBundleInfoDictionaryVersion": "6.0",
                "LSMinimumSystemVersion": "13.0"
            ]
            let plistData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try plistData.write(to: contents.appendingPathComponent("Info.plist"))
            let executable = macOS.appendingPathComponent("MoleDeskUninstallTest")
            try "#!/bin/bash\necho 'MoleDesk disposable uninstall probe'\n".write(to: executable, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
        } catch {
            cleanupTestArtifacts()
            try? "Could not create disposable test app: \(error)\n".write(toFile: root + "/real-uninstall-probe-error.txt", atomically: true, encoding: .utf8)
            exit(10)
        }
        _ = await MoleRunner.run(executable: "/usr/bin/codesign", arguments: ["--force", "--deep", "--sign", "-", appURL.path], timeout: 15)

        var checks: [[String: Any]] = []
        func record(_ name: String, _ passed: Bool, _ detail: String = "") {
            checks.append(["name": name, "passed": passed, "detail": detail])
            print("\(passed ? "ok  " : "FAIL ") \(name) \(detail)")
        }

        let model = AppModel()
        model.uninstallTimeout = 60
        await model.start()
        record("real engine is the installed Mole 1.78.0", model.engine?.version == "1.78.0" && model.engine?.origin == .localInstall, model.engine?.executablePath ?? "nil")
        await model.loadInstalledApps(force: true)
        record("disposable probe app is listed", model.uninstallState.apps.contains(where: { $0.invocationName == token }), "listed apps=\(model.uninstallState.apps.count)")

        if let app = model.uninstallState.apps.first(where: { $0.invocationName == token }) {
            model.selectAppForUninstall(app)
            await model.previewUninstall()
            let preview = model.uninstallState.preview
            let raw = preview.map { MDText.normalizedOutput($0) } ?? ""
            let localized = MoleLocalizer.uninstallText(raw)
            record("real preview exits 0", preview?.exitCode == 0, "exit=\(preview?.exitCode ?? -1)")
            record("real preview has a removal plan", raw.lowercased().contains("files to be removed:"))
            record("real preview localized", localized.contains("将移除的文件") && localized.contains("只读预览") && !localized.contains("Files to be removed:"))
            let eligibility = model.inAppUninstallEligibility(for: app)
            record("real disposable app is eligible for in-app uninstall", eligibility.allowed, eligibility.reason ?? "")
            try? raw.write(toFile: root + "/real-uninstall-preview.raw.txt", atomically: true, encoding: .utf8)
            try? localized.write(toFile: root + "/real-uninstall-preview.zh.txt", atomically: true, encoding: .utf8)

            if eligibility.allowed {
                let started = Date()
                await model.startInAppUninstall()
                let elapsed = Date().timeIntervalSince(started)
                let execution = model.uninstallExecution
                let outcome = execution?.outcome
                record("real in-app uninstall succeeded", execution?.succeeded == true, "exit=\(outcome?.exitCode ?? -1) duration=\(elapsed)")
                record("real PTY confirmation was observed", outcome?.didConfirm == true)
                record("real uninstall was not blocked by admin prompt", outcome?.blockedByAdmin == false)
                record("real uninstall was not timed out", outcome?.timedOut == false)
                record("real app bundle is gone", !fm.fileExists(atPath: appURL.path))
                let trashItems = (try? fm.contentsOfDirectory(at: trash, includingPropertiesForKeys: nil, options: [])) ?? []
                let trashed = trashItems.filter { $0.lastPathComponent.contains(token) }
                record("real app bundle was moved to Trash", !trashed.isEmpty, trashed.map(\.lastPathComponent).joined(separator: ", "))
                record("real result output has Mole summary", (execution?.logText.contains("卸载完成") == true) && (execution?.logText.contains("已移除 1 个应用") == true), execution?.logText ?? "")
                record("installed app list refreshed after success", !model.uninstallState.apps.contains(where: { $0.invocationName == token }), "listed apps=\(model.uninstallState.apps.count)")
                try? (execution?.rawOutput ?? "").write(toFile: root + "/real-uninstall-run.raw.txt", atomically: true, encoding: .utf8)
                try? (execution?.logText ?? "").write(toFile: root + "/real-uninstall-run.zh.txt", atomically: true, encoding: .utf8)
            }
        } else {
            record("real disposable app was found for uninstall", false)
        }

        cleanupTestArtifacts()
        let report: [String: Any] = [
            "token": token,
            "checks": checks,
            "passed": checks.allSatisfy { ($0["passed"] as? Bool) == true },
            "finishedAt": ISO8601DateFormatter().string(from: Date())
        ]
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: reportURL)
        } catch {
            try? "report write error: \(error)\n".write(toFile: root + "/real-uninstall-probe-error.txt", atomically: true, encoding: .utf8)
        }
        exit(checks.allSatisfy { ($0["passed"] as? Bool) == true } ? 0 : 1)
    }
}
