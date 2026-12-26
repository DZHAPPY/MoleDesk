import Foundation

/// End-to-end safety test for the in-app uninstall pipeline. It uses only an
/// isolated fake PTY engine; it never launches a real uninstall.
@main
struct UninstallProbeMain {
    @MainActor
    static func main() async {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().path
        // Space-free paths for the PTY probe. The wrapper also exports
        // MOLEDESK_TEST_APPS_DIR so a cached ProcessInfo environment cannot
        // change what the fake engine sees.
        let fake = "/tmp/moledesk-pty-test/fake-mole"
        let appsDir = "/tmp/moledesk-pty-apps"
        let reportURL = URL(fileURLWithPath: root + "/build/uninstall-pty-probe.json")
        let rawDir = root + "/build/pty-raw"

        setenv("MOLEDESK_TEST_APPS_DIR", appsDir, 1)

        try? FileManager.default.createDirectory(atPath: appsDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(atPath: rawDir, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(atPath: appsDir + "/.removed-demo")
        for name in ["Demo App", "Admin Demo", "NoPrompt Demo", "Another App"] {
            try? FileManager.default.createDirectory(atPath: "\(appsDir)/\(name).app", withIntermediateDirectories: true)
        }
        var failures = 0
        var lines: [String] = []
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if condition() {
                lines.append("ok  \(message)")
                print("  ok  \(message)")
            } else {
                failures += 1
                lines.append("FAIL  \(message)")
                fputs("FAIL  \(message)\n", stderr)
            }
        }
        func makeApp(_ name: String) -> InstalledApp {
            InstalledApp(
                name: name,
                bundleID: "com.example.\(name.lowercased().replacingOccurrences(of: " ", with: ""))",
                source: "App",
                uninstallName: name,
                path: "\(appsDir)/\(name).app",
                size: "1MB"
            )
        }
        func save(_ text: String, _ name: String) {
            try? text.write(toFile: rawDir + "/" + name, atomically: true, encoding: .utf8)
        }

        // 1) Full AppModel state machine: preview -> native confirm state ->
        // in-app uninstall -> outcome -> refreshed list.
        let model = AppModel()
        model.engine = EngineInfo(executablePath: fake, version: "9.9.9-pty", origin: .override)
        model.bootstrapDone = true
        await model.refreshStatus(showLoading: true)
        await model.refreshHistory()
        check(model.engine?.version == "9.9.9-pty", "fake PTY engine discovered")
        await model.loadInstalledApps(force: true)
        check(model.uninstallState.apps.count == 4, "fake installed app list loaded")
        if let app = model.uninstallState.apps.first(where: { $0.invocationName == "Demo App" }) {
            model.selectAppForUninstall(app)
            check(!model.inAppUninstallEligibility(for: app).allowed, "in-app uninstall is blocked before a fresh preview")
            await model.previewUninstall()
            check(model.uninstallState.preview != nil, "preview generated for selected app")
            check(model.inAppUninstallEligibility(for: app).allowed, "eligibility allows a normal writable app after preview")

            let started = Date()
            await model.startInAppUninstall()
            let elapsed = Date().timeIntervalSince(started)
            let execution = model.uninstallExecution
            check(execution?.succeeded == true, "AppModel reports a successful in-app uninstall")
            check(execution?.outcome?.didConfirm == true, "confirmation was sent only after the prompt was observed")
            check(execution?.outcome?.blockedByAdmin == false, "normal app did not hit an admin prompt")
            check(elapsed < 12, "in-app uninstall finishes promptly with fake PTY engine")
            check(execution?.logText.contains("卸载完成") == true, "result log is localized")
            check(execution?.logText.contains("已移除 1 个应用") == true, "result summary is localized")
            check(execution?.logText.contains("将移除的文件") == true, "preview block in PTY transcript is localized")
            check(execution?.logText.contains("已由你在应用内确认") == true, "confirmation prompt wording was localized")
            check(model.uninstallState.selectedID == nil, "successful uninstall clears the removed app selection after list refresh")
            check(model.uninstallState.apps.count == 3, "successful uninstall refreshes installed app list")
            save(execution?.rawOutput ?? "", "appmodel-demo.raw.txt")
            save(execution?.logText ?? "", "appmodel-demo.zh.txt")
        } else {
            check(false, "Demo App missing from fake installed app list")
        }
        model.clearFinishedUninstallExecution()
        check(model.uninstallExecution == nil, "finished outcome can be cleared")

        let engine = EngineInfo(executablePath: fake, version: "9.9.9-pty", origin: .override)

        // 2) Direct runner test — normal confirmation/removal.
        var updateCount = 0
        let good = await MoleUninstallRunner.run(engine: engine, app: makeApp("Demo App"), timeout: 20) { _ in
            updateCount += 1
        }
        let goodRaw = good.rawOutput
        let goodPlain = MoleTerminalText.plainText(goodRaw)
        let goodChinese = MoleLocalizer.uninstallText(goodPlain)
        save(goodRaw, "runner-good.raw.txt")
        save(goodChinese, "runner-good.zh.txt")
        check(good.didConfirm, "runner observed the confirmation prompt before sending Enter")
        check(good.exitCode == 0 && !good.blockedByAdmin && !good.timedOut, "runner completes the normal fake uninstall")
        check(goodRaw.contains("Uninstall complete"), "runner captures Mole's completion output")
        check(goodChinese.contains("卸载完成") && goodChinese.contains("Demo App"), "runner transcript keeps app name while translating status")
        check(updateCount > 0, "runner streams at least one output update")
        check(!goodRaw.contains("ERROR:"), "normal fake engine saw no unexpected input")

        // 3) Admin prompt after confirmation must abort before fake removal.
        let admin = await MoleUninstallRunner.run(engine: engine, app: makeApp("Admin Demo"), timeout: 20) { _ in }
        let adminRaw = admin.rawOutput
        let adminChinese = MoleLocalizer.uninstallText(MoleTerminalText.plainText(adminRaw))
        save(adminRaw, "runner-admin.raw.txt")
        save(adminChinese, "runner-admin.zh.txt")
        check(admin.didConfirm, "admin case reached the confirmation prompt")
        check(admin.blockedByAdmin, "runner detects Mole's admin requirement after confirmation")
        check(admin.exitCode != 0, "admin case does not report a zero exit status")
        check(adminRaw.contains("Admin required"), "admin prompt was actually observed")
        check(!adminRaw.contains("Uninstall complete") && !adminRaw.contains("ERROR: runner supplied input after admin prompt"), "no removal completed and no password/input was sent to the admin prompt")
        check(adminChinese.contains("需要管理员权限") || adminChinese.contains("管理员"), "admin transcript is partly localized for the outcome view")

        // 4) Unknown/non-matching app must not receive an automatic Enter.
        let noPrompt = await MoleUninstallRunner.run(engine: engine, app: makeApp("NoPrompt Demo"), timeout: 10) { _ in }
        let noPromptChinese = MoleLocalizer.uninstallText(MoleTerminalText.plainText(noPrompt.rawOutput))
        save(noPrompt.rawOutput, "runner-noprompt.raw.txt")
        save(noPromptChinese, "runner-noprompt.zh.txt")
        check(!noPrompt.didConfirm, "no confirmation is sent when Mole shows no confirmation prompt")
        check(noPrompt.exitCode == 1 && !noPrompt.blockedByAdmin, "no-prompt failure exits without starting removals")
        check(noPromptChinese.contains("没有找到匹配的应用"), "no-match message is localized")

        var report: [String: Any] = [
            "failures": failures,
            "checks": lines,
            "engine": model.engine?.executablePath ?? "nil",
            "bootstrapError": model.bootstrapError ?? "",
            "appsDir": appsDir,
            "updateCount": updateCount,
            "good": [
                "exitCode": Int(good.exitCode), "didConfirm": good.didConfirm,
                "blockedByAdmin": good.blockedByAdmin, "duration": good.duration
            ],
            "admin": [
                "exitCode": Int(admin.exitCode), "didConfirm": admin.didConfirm,
                "blockedByAdmin": admin.blockedByAdmin, "duration": admin.duration
            ],
            "noPrompt": [
                "exitCode": Int(noPrompt.exitCode), "didConfirm": noPrompt.didConfirm,
                "blockedByAdmin": noPrompt.blockedByAdmin, "duration": noPrompt.duration
            ]
        ]
        report["finishedAt"] = ISO8601DateFormatter().string(from: Date())
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: reportURL)
        } catch {
            try? "probe report write error: \(error)".write(toFile: root + "/build/uninstall-pty-probe-error.txt", atomically: true, encoding: .utf8)
        }
        print(failures == 0 ? "\nAll uninstall PTY tests passed." : "\n\(failures) uninstall PTY test(s) failed.")
        exit(failures == 0 ? 0 : 1)
    }
}
