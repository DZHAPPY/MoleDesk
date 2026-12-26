import Foundation
import AppKit

var failures = 0

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if condition() {
        print("  ok  \(message)")
    } else {
        failures += 1
        fputs("FAIL  \(message)\n", stderr)
    }
}

func fixture(_ name: String) throws -> String {
    let base = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
    return try String(contentsOf: base.appendingPathComponent("Fixtures/\(name)"), encoding: .utf8)
}

func result(_ text: String, arguments: [String] = []) -> CommandResult {
    CommandResult(
        arguments: arguments,
        standardOutput: text,
        standardError: "",
        exitCode: 0,
        startedAt: Date(),
        duration: 0.1,
        timedOut: false
    )
}

func containsChinese(_ text: String) -> Bool {
    text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
}

print("ANSI and shell quoting")
let ansi = "\u{001B}[2J\u{001B}[HHello \u{001B}[32mWorld\u{001B}[0m\r\nNext"
check(MDText.stripANSI(ansi) == "Hello World\nNext", "strips CSI/clear/color codes and normalizes newlines")
check(MDText.shellQuote("a'b") == "'a'\\''b'", "shell single-quote escaping")

print("Status decoding and derived metrics")
let statusText = try fixture("status.json")
let decoder = JSONDecoder()
let status = try decoder.decode(StatusSnapshot.self, from: Data(statusText.utf8))
check(status.healthScore == 95, "health score decoded")
check(status.healthTitle == "状态优秀", "health message localized")
check(status.primaryDisk?.mount == "/", "primary disk selected")
check(status.diskUsedPercent != nil && abs(status.diskUsedPercent! - 65.98) < 0.01, "disk percentage")
check(status.memoryUsedPercent != nil && abs(status.memoryUsedPercent! - 76.95) < 0.01, "memory percentage")
check(status.downloadSpeed > 0.03, "network rates summed")
check(status.activeIP == "192.0.2.10", "active IP chosen")
check(status.healthTitle == "状态优秀", "localized health title")

print("History, analyze, and apps decoding")
let history = try decoder.decode(HistoryReport.self, from: Data(try fixture("history.json").utf8))
check(history.sessionItems.count == 2, "history sessions decoded")
check(history.deletionItems.count == 2, "history deletion entries decoded")
check(history.sessionItems[0].displayTitle == "清理会话", "clean session localized")
check(history.sessionItems[0].isClosed, "closed session detected")
check(!history.sessionItems[1].isClosed, "open-ended session detected")
check(history.deletionItems[0].mode == "trash", "deletion mode decoded")
check(history.logs?.operations?.hasSuffix("operations.log") == true, "log locations decoded")

let analyze = try decoder.decode(AnalyzeReport.self, from: Data(try fixture("analyze.json").utf8))
check(analyze.sortedEntries.count == 3, "analyze entries decoded")
check(analyze.sortedEntries.first?.displayName == "Archive.zip", "analyze entries sorted largest first")
check(analyze.scanStatus == "complete", "analyze scan status decoded")
check(analyze.largeFiles?.count == 1, "large files decoded")
check(analyze.totalSize == 2_390_000_000, "analyze total size")

let apps = try decoder.decode([InstalledApp].self, from: Data(try fixture("apps.json").utf8))
check(apps.count == 2, "installed app list decoded")
check(apps[0].sourceTitle == "应用程序", "app source localized")
check(apps[0].invocationName == "Demo App", "uninstall name decoded")

print("Clean preview parsing")
let cleanText = try fixture("clean-dry-run.txt")
let cleanResult = result(cleanText, arguments: ["clean", "--dry-run"])
let cleanDoc = PreviewParser.parse(cleanResult, action: .clean)
if ProcessInfo.processInfo.environment["MOLEDESK_PRINT_PREVIEW"] == "1" {
    print("--- localized clean preview ---")
    print("HEADLINE:", cleanDoc.headline)
    for section in cleanDoc.sections {
        print("SECTION:", section.title)
        for row in section.rows {
            print("  ROW:", row.symbol, "|", row.title, "|", row.detail, "|", row.tone)
        }
    }
    print("NOTES:", cleanDoc.notes)
    print("DISPLAY:", cleanDoc.displayText)
}
check(cleanDoc.headline == "预计可释放 1.51GB", "clean headline extracted from Mole output")
check(cleanDoc.detailLine?.contains("107") == true, "clean item count extracted")
check(cleanDoc.sections.count >= 10, "clean sections parsed")
check(cleanDoc.skippedCount > 0, "skipped rows identified")
check(cleanDoc.notes.contains(where: { $0.contains("系统级缓存需要管理员权限") }), "sudo limitation surfaced in Chinese")
let allCleanRows = cleanDoc.sections.flatMap(\.rows)
check(allCleanRows.contains(where: { $0.title == "废纸篓" && $0.tone == .skipped }), "Trash skip identified and translated")
check(allCleanRows.contains(where: { $0.title == "用户应用缓存" && $0.tone == .eligible }), "eligible cache identified and translated")
check(allCleanRows.contains(where: { $0.title == "Gradle 缓存" && $0.tone == .review }), "large files marked for review and translated")
check(allCleanRows.allSatisfy { containsChinese($0.title) }, "every clean row title is localized while product names remain")
check(allCleanRows.allSatisfy { !$0.detail.contains(" items") && !$0.detail.contains("dry") && !$0.detail.contains("skipped") && !$0.detail.contains("would clean") }, "clean row details no longer expose raw English status words")
check(cleanDoc.notes.allSatisfy { containsChinese($0) }, "clean notes are localized")
check(cleanDoc.sections.allSatisfy { containsChinese($0.title) }, "clean section headings are localized")
check(cleanDoc.sections.last?.title == "项目构建产物" && !(cleanDoc.sections.last?.rows.contains(where: { $0.title.contains("Dry run complete") }) ?? true), "summary footer is not misrendered as a cleanup item")
check(cleanDoc.rawText.contains("Potential space") && cleanDoc.rawText.contains("User app cache"), "English raw output remains available for support")

print("Optimize preview parsing")
let optimizeText = try fixture("optimize-dry-run.txt")
let optimizeDoc = PreviewParser.parse(result(optimizeText, arguments: ["optimize", "--dry-run"]), action: .optimize)
if ProcessInfo.processInfo.environment["MOLEDESK_PRINT_PREVIEW"] == "1" {
    print("--- localized optimize preview ---")
    print("HEADLINE:", optimizeDoc.headline, "| DETAIL:", optimizeDoc.detailLine ?? "")
    for section in optimizeDoc.sections {
        print("SECTION:", section.title)
        for row in section.rows { print("  ROW:", row.title, "|", row.detail) }
    }
    print("NOTES:", optimizeDoc.notes)
}
check(optimizeDoc.headline.contains("项优化"), "optimize headline extracted")
check(optimizeDoc.sections.count >= 5, "optimize sections parsed")
check(optimizeDoc.rawText.contains("DRY RUN"), "raw preview retained")
check(optimizeDoc.detailLine?.contains("项无需改动") == true, "optimize summary counters localized")
check(optimizeDoc.sections.allSatisfy { containsChinese($0.title) }, "optimize section headings localized")
check(optimizeDoc.sections.flatMap(\.rows).allSatisfy { containsChinese($0.title) }, "optimize rows localized")

print("Tool preview fallbacks")
let installerText = try fixture("installer-dry-run.txt")
let installerDoc = PreviewParser.parse(result(installerText), action: .installer)
if ProcessInfo.processInfo.environment["MOLEDESK_PRINT_PREVIEW"] == "1" {
    print("--- localized installer preview ---")
    print("HEADLINE:", installerDoc.headline)
    for section in installerDoc.sections {
        print("SECTION:", section.title)
        for row in section.rows { print("  ROW:", row.title, "|", row.detail) }
    }
    print("DISPLAY:", installerDoc.displayText)
}
check(installerDoc.headline.contains("安装包"), "installer count surfaced")
check(installerDoc.sections.count == 1 && installerDoc.sections.first?.title == "发现的安装包", "installer entries are structured in Chinese")
check(installerDoc.sections.first?.rows.count == 8, "all installer entries parsed")
check(installerDoc.sections.first?.rows.first?.title == "ExampleBrowser.dmg", "installer file name is preserved")
check(installerDoc.sections.first?.rows.first?.detail.contains("下载文件夹") == true, "installer source label localized")
check(installerDoc.rawText.contains("DRY RUN MODE"), "installer English raw output remains available")
let slimDoc = PreviewParser.parse(result("○ DRY RUN MODE, No apps will be changed\n\n✓ No apps with Intel code to remove\n"), action: .slim)
check(slimDoc.headline == "没有需要瘦身的应用", "slim no-op recognized")
let slimListDoc = PreviewParser.parse(result(try fixture("slim-dry-run.txt")), action: .slim)
if ProcessInfo.processInfo.environment["MOLEDESK_PRINT_PREVIEW"] == "1" {
    print("--- localized slim preview ---")
    print("HEADLINE:", slimListDoc.headline, "| DETAIL:", slimListDoc.detailLine ?? "")
    for section in slimListDoc.sections {
        print("SECTION:", section.title)
        for row in section.rows { print("  ROW:", row.title, "|", row.detail) }
    }
    let uninst = MoleLocalizer.uninstallText(try fixture("uninstall-preview.txt"))
    print("--- localized uninstall preview ---")
    print(uninst)
}
check(slimListDoc.headline == "3 个应用含 Intel 代码", "slim app count extracted")
check(slimListDoc.detailLine == "预计可移除 162.0MB 的 Intel 代码", "slim reclaimable size extracted")
check(slimListDoc.sections.first?.title == "可瘦身的应用" && slimListDoc.sections.first?.rows.count == 3, "slim apps are structured")
check(slimListDoc.sections.first?.rows.first?.title == "Demo App", "slim app name is preserved")
check(slimListDoc.sections.first?.rows.first?.detail.contains("可移除") == true, "slim row explanation localized")
let purgeDoc = PreviewParser.parse(result("○ DRY RUN MODE, No project artifacts will be removed\n\nPurge Project Artifacts\n\nNo items selected\n"), action: .purge)
check(purgeDoc.displayText.contains("只读预览") && purgeDoc.displayText.contains("未选择任何项目"), "purge fallback output localized")
check(purgeDoc.rawText.contains("No items selected"), "purge raw output retained")

print("Uninstall translation")
let uninstallRaw = try fixture("uninstall-preview.txt")
let uninstallLocalized = MoleLocalizer.uninstallText(uninstallRaw)
check(uninstallLocalized.contains("只读预览"), "uninstall dry-run banner localized")
check(uninstallLocalized.contains("找到 1 个应用"), "uninstall matched count localized")
check(uninstallLocalized.contains("将移除的文件"), "uninstall file heading localized")
check(uninstallLocalized.contains("保留的个人数据"), "uninstall kept-data heading localized")
check(uninstallLocalized.contains("上次使用"), "last-used label localized")
check(uninstallLocalized.contains("/Applications/Demo App.app") && uninstallLocalized.contains("Demo App"), "uninstall paths and names remain unchanged")
check(!uninstallLocalized.contains("Files to be removed:") && !uninstallLocalized.contains("Personal data kept:"), "uninstall primary text no longer exposes raw English headings")
let uninstallResultText = MoleLocalizer.uninstallText("Uninstall complete\nRemoved 1 app · 19.7MB: Demo App\nKept 1 system-level path, which Mole never removes")
check(uninstallResultText.contains("卸载完成") && uninstallResultText.contains("已移除 1 个应用"), "uninstall result summary localized")
check(uninstallResultText.contains("保留了 1 个系统级路径"), "uninstall kept-system notice localized")
let ttySample = "\u{001B}[?25l\u{001B}[K⠖ Scanning files...\r\n\u{001B}[K⠖ Cleaning system files...\r\nFiles to be removed:\r\n  ✓ /Applications/Demo App.app\r\n\u{001B}]7501;state=working:app=mole\u{001B}\\\nUninstall complete\r\n\u{001B}[?25h"
let ttyPlain = MoleTerminalText.plainText(ttySample)
check(!ttyPlain.contains("Scanning") && !ttyPlain.contains("Cleaning system files"), "Braille spinner frames are removed from the PTY transcript")
check(ttyPlain.contains("Files to be removed:") && ttyPlain.contains("Uninstall complete"), "meaningful lines survive PTY cleanup")
let relativeDate = MoleLocalizer.uninstallText("1. Demo App  19.7MB  |  Last: Today\nPassword: ^C")
if ProcessInfo.processInfo.environment["MOLEDESK_PRINT_PREVIEW"] == "1" { print("RELATIVE:", relativeDate) }
check(relativeDate.contains("上次使用：今天") && relativeDate.contains("密码：（已中断）"), "relative Today and interrupted password prompt are localized")

print("Engine and terminal helpers")
let engine = EngineInfo(executablePath: "/opt/homebrew/bin/mole", version: "1.78.0", origin: .localInstall)
let script = TerminalLauncher.scriptText(engine: engine, arguments: ["uninstall", "--keep-data", "Demo's App"], title: "Mole · 卸载 Demo's App")
check(script.contains("exec '/opt/homebrew/bin/mole' 'uninstall' '--keep-data' 'Demo'\\''s App'"), "terminal script safely quotes engine arguments")
check(script.contains("export PATH='/opt/homebrew/bin:"), "terminal script extends PATH")

if failures > 0 {
    fputs("\n\(failures) test(s) failed\n", stderr)
    exit(1)
}
print("\nAll parser tests passed.")
