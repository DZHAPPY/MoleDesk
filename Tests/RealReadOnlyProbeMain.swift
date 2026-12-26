import Foundation

/// Read-only check against the real installed Mole. It generates uninstall
/// previews only; it never calls startInAppUninstall or any mutating command.
@main
struct RealReadOnlyProbeMain {
    @MainActor
    static func main() async {
        let projectRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().path
        let root = projectRoot + "/build"
        let reportURL = URL(fileURLWithPath: root + "/real-readonly-probe.json")
        let outDir = root + "/real-readonly"
        try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(atPath: reportURL.path)

        let model = AppModel()
        await model.start()
        await model.loadInstalledApps(force: true)
        var report: [String: Any] = [
            "engine": model.engine?.executablePath ?? "nil",
            "engineVersion": model.engine?.version ?? "nil",
            "appsCount": model.uninstallState.apps.count,
            "appsError": model.uninstallState.appsError ?? "",
            "statusDecoded": model.status != nil,
            "historySessions": model.history?.sessionItems.count ?? -1
        ]

        let candidates = Array(model.uninstallState.apps.filter { app in
            (app.source ?? "").lowercased() == "app"
                && (app.path ?? "").hasPrefix("/Applications/")
        }.prefix(3))
        var previews: [[String: Any]] = []
        for app in candidates {
            model.selectAppForUninstall(app)
            await model.previewUninstall()
            let preview = model.uninstallState.preview
            let raw = preview.map { MDText.normalizedOutput($0) } ?? ""
            let localized = MoleLocalizer.uninstallText(raw)
            let eligibility = model.inAppUninstallEligibility(for: app)
            let parent = URL(fileURLWithPath: app.path ?? "").deletingLastPathComponent().path
            if !raw.isEmpty { try? raw.write(toFile: outDir + "/\(app.displayName)-raw.txt", atomically: true, encoding: .utf8) }
            if !localized.isEmpty { try? localized.write(toFile: outDir + "/\(app.displayName)-zh.txt", atomically: true, encoding: .utf8) }
            previews.append([
                "name": app.displayName,
                "source": app.source ?? "",
                "pathExists": FileManager.default.fileExists(atPath: app.path ?? ""),
                "parentWritable": FileManager.default.isWritableFile(atPath: parent),
                "previewExit": Int(preview?.exitCode ?? -1),
                "previewTimedOut": preview?.timedOut ?? true,
                "previewNameMatches": model.uninstallState.previewName == app.displayName,
                "rawHasFilePlan": raw.lowercased().contains("files to be removed:"),
                "localizedHasChineseHeadings": localized.contains("将移除的文件") && localized.contains("只读预览"),
                "localizedStillHasEnglishHeadings": localized.contains("Files to be removed:") || localized.contains("Personal data kept:"),
                "eligibilityAllowed": eligibility.allowed,
                "eligibilityReason": eligibility.reason ?? ""
            ])
        }
        report["previews"] = previews
        do {
            let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: reportURL)
        } catch {
            try? "report write error: \(error)".write(toFile: root + "/real-readonly-probe-error.txt", atomically: true, encoding: .utf8)
        }
        print("real read-only probe complete")
        exit(0)
    }
}
