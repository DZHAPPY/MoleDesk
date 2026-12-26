import Foundation
import SwiftUI
import AppKit

struct OperationState {
    var preview: CommandResult?
    var previewAt: Date?
    var isPreviewing = false
    var previewError: String?
    var execution: CommandResult?
    var isRunning = false
    var runStartedAt: Date?
    var runError: String?

    var isBusy: Bool { isPreviewing || isRunning }
}

struct AnalyzeState {
    var path: String = NSHomeDirectory()
    var report: AnalyzeReport?
    var isLoading = false
    var error: String?
    var notice: String?
    var lastScan: Date?
}

struct UninstallState {
    var apps: [InstalledApp] = []
    var appsLoaded = false
    var appsLoading = false
    var appsError: String?
    var selectedID: String?
    var preview: CommandResult?
    var previewAt: Date?
    var previewName: String?
    var isPreviewing = false
    var previewError: String?

    var selectedApp: InstalledApp? {
        guard let selectedID else { return nil }
        return apps.first(where: { $0.id == selectedID })
    }
}

struct InAppUninstallEligibility {
    let allowed: Bool
    let reason: String?

    static let allowedResult = InAppUninstallEligibility(allowed: true, reason: nil)
    static func blocked(_ reason: String) -> InAppUninstallEligibility {
        InAppUninstallEligibility(allowed: false, reason: reason)
    }
}

struct UninstallExecutionState {
    let appName: String
    let appPath: String?
    let appID: String
    let startedAt: Date
    var rawOutput = ""
    var logText = ""
    var stage = "正在启动 Mole 卸载引擎…"
    var outcome: UninstallRunOutcome?
    var finishedAt: Date?
    var succeeded = false

    var isRunning: Bool { outcome == nil }
}

struct AlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

@MainActor
final class AppModel: ObservableObject {
    @Published var section: SidebarSection = .overview
    @Published var engine: EngineInfo?
    @Published var bootstrapDone = false
    @Published var bootstrapError: String?

    @Published var status: StatusSnapshot?
    @Published var statusLoading = false
    @Published var statusError: String?
    @Published var statusNotice: String?
    @Published var statusUpdated: Date?

    @Published var cleanState = OperationState()
    @Published var optimizeState = OperationState()
    @Published var toolStates: [MoleAction: OperationState] = [:]

    @Published var analyzeState = AnalyzeState()

    @Published var history: HistoryReport?
    @Published var historyLoading = false
    @Published var historyError: String?
    @Published var historyLoaded = false

    @Published var uninstallState = UninstallState()
    @Published var uninstallExecution: UninstallExecutionState?

    @Published var activeToolSheet: MoleAction?
    @Published var alert: AlertMessage?

    /// Defaults to 15 minutes. Exposed so automated probes can use a shorter
    /// bound without changing production behaviour.
    var uninstallTimeout: TimeInterval = 900

    private var started = false
    private var pollTask: Task<Void, Never>?

    // MARK: - Lifecycle

    func start() async {
        guard !started else { return }
        started = true
        bootstrapError = nil
        guard let discovered = await MoleRunner.discover() else {
            bootstrapDone = true
            bootstrapError = "没有找到可用的 Mole 引擎。请先在“终端”运行 brew install mole，然后点击“重新检测”。"
            return
        }
        engine = discovered
        bootstrapDone = true
        await refreshStatus(showLoading: true)
        await refreshHistory()
        startPolling()
    }

    func retryBootstrap() async {
        started = false
        bootstrapDone = false
        engine = nil
        bootstrapError = nil
        await start()
    }

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                if Task.isCancelled { break }
                await self?.refreshStatus(showLoading: false)
            }
        }
    }

    // MARK: - Status

    func refreshStatus(showLoading: Bool = false) async {
        guard let engine, !statusLoading else { return }
        if status == nil || showLoading { statusLoading = true }
        let result = await MoleRunner.run(
            engine: engine,
            arguments: ["status", "--json"],
            timeout: 25,
            environment: ["MO_NO_OPLOG": "1"]
        )
        statusLoading = false

        let text = MDText.stripANSI(result.standardOutput)
        if let snapshot = decodeJSON(StatusSnapshot.self, from: text) {
            status = snapshot
            statusUpdated = Date()
            statusError = nil
            let errorText = MDText.stripANSI(result.standardError).trimmingCharacters(in: .whitespacesAndNewlines)
            if result.timedOut {
                statusNotice = result.errorDescription
            } else if !errorText.isEmpty {
                statusNotice = "Mole 提示：\(errorText)"
            } else if result.exitCode != 0 {
                statusNotice = "Mole 状态采集返回了状态 \(result.exitCode)，已保留可用数据。"
            } else {
                statusNotice = nil
            }
        } else if let message = result.errorDescription {
            statusError = message
        } else {
            let detail = result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            statusError = detail.isEmpty ? "无法解析 Mole 的实时状态数据。" : "无法解析 Mole 的实时状态数据：\(detail)"
        }
    }

    // MARK: - History

    func refreshHistory() async {
        guard let engine, !historyLoading else { return }
        historyLoading = true
        let result = await MoleRunner.run(
            engine: engine,
            arguments: ["history", "--json", "--limit", "200"],
            timeout: 30,
            environment: ["MO_NO_OPLOG": "1"]
        )
        historyLoading = false
        if let report = decodeJSON(HistoryReport.self, from: MDText.stripANSI(result.standardOutput)) {
            history = report
            historyError = nil
            historyLoaded = true
            if result.exitCode != 0 {
                historyError = "Mole 返回状态 \(result.exitCode)，以下为最近成功读取的记录。"
            }
        } else {
            historyError = result.errorDescription ?? "无法解析 Mole 的活动记录。"
        }
    }

    func refreshHistoryIfNeeded() async {
        if !historyLoaded || history == nil { await refreshHistory() }
    }

    // MARK: - Cleanup / optimize / tools

    func state(for action: MoleAction) -> OperationState {
        switch action {
        case .clean: return cleanState
        case .optimize: return optimizeState
        case .installer, .purge, .slim: return toolStates[action] ?? OperationState()
        }
    }

    private func setState(_ action: MoleAction, _ state: OperationState) {
        switch action {
        case .clean: cleanState = state
        case .optimize: optimizeState = state
        case .installer, .purge, .slim: toolStates[action] = state
        }
    }

    private func previewTimeout(for action: MoleAction) -> TimeInterval {
        switch action {
        case .clean, .purge: return 300
        case .optimize, .installer, .slim: return 180
        }
    }

    func preview(_ action: MoleAction) async {
        guard let engine else { return }
        var work = state(for: action)
        guard !work.isPreviewing, !work.isRunning else { return }

        work.isPreviewing = true
        work.previewError = nil
        work.execution = nil
        work.runError = nil
        setState(action, work)

        let result = await MoleRunner.run(
            engine: engine,
            arguments: action.previewArguments,
            timeout: previewTimeout(for: action),
            environment: ["MO_NO_OPLOG": "1"]
        )

        work = state(for: action)
        work.isPreviewing = false
        let cleanText = MDText.normalizedOutput(result)
        if cleanText.isEmpty && !result.succeeded {
            work.previewError = result.errorDescription ?? "Mole 没有返回可显示的预览结果。"
        } else {
            work.preview = result
            work.previewAt = Date()
            work.previewError = result.timedOut ? result.errorDescription : nil
        }
        setState(action, work)
    }

    func previewClean() async { await preview(.clean) }
    func previewOptimize() async { await preview(.optimize) }

    func previewTool(_ action: MoleAction) async {
        guard MoleAction.toolActions.contains(action) else { return }
        await preview(action)
    }

    func run(_ action: MoleAction) async {
        guard let engine, action.supportsDirectRun else { return }
        var work = state(for: action)
        guard !work.isRunning, !work.isPreviewing, work.preview != nil else { return }

        work.isRunning = true
        work.runStartedAt = Date()
        work.runError = nil
        work.execution = nil
        setState(action, work)

        let timeout: TimeInterval = action == .clean ? 1800 : 900
        let result = await MoleRunner.run(
            engine: engine,
            arguments: action.interactiveArguments,
            timeout: timeout
        )

        work = state(for: action)
        work.isRunning = false
        work.preview = nil
        work.previewAt = nil
        work.execution = result
        let cleanText = MDText.normalizedOutput(result)
        if cleanText.isEmpty && !result.succeeded {
            work.runError = result.errorDescription ?? "Mole 没有返回运行结果。"
        } else {
            work.runError = result.timedOut ? result.errorDescription : nil
        }
        setState(action, work)

        await refreshStatus(showLoading: false)
        await refreshHistory()
    }

    func runClean() async { await run(.clean) }
    func runOptimize() async { await run(.optimize) }

    // MARK: - Terminal hand-off

    func openInTerminal(arguments: [String], title: String) async {
        guard let engine else { return }
        do {
            try await TerminalLauncher.open(engine: engine, arguments: arguments, title: title)
        } catch {
            alert = AlertMessage(
                title: "无法打开终端",
                message: "\(error.localizedDescription)\n\n你仍然可以在“终端”中手动运行 Mole。"
            )
        }
    }

    func continueInTerminal(_ action: MoleAction) async {
        await openInTerminal(arguments: action.interactiveArguments, title: action.terminalTitle)
    }

    func openMoleMenu() async {
        await openInTerminal(arguments: [], title: "Mole · 主菜单")
    }

    func openWhitelist(for action: MoleAction) async {
        await openInTerminal(arguments: [action.rawValue, "--whitelist"], title: "Mole · \(action.title)保护名单")
    }

    func openTouchID() async {
        await openInTerminal(arguments: ["touchid"], title: "Mole · Touch ID for sudo")
    }

    func openUpdate() async {
        await openInTerminal(arguments: ["update"], title: "Mole · 更新")
    }

    func openAnalyzerInTerminal() async {
        let path = analyzeState.path
        await openInTerminal(arguments: ["analyze", path], title: "Mole · 交互式空间分析")
    }

    // MARK: - Disk analysis

    func scanAnalyze(path: String? = nil) async {
        guard let engine, !analyzeState.isLoading else { return }
        let rawPath = path ?? analyzeState.path
        let expanded = (rawPath.trimmingCharacters(in: .whitespacesAndNewlines) as NSString).expandingTildeInPath
        var isDirectory: ObjCBool = false
        guard !expanded.isEmpty,
              FileManager.default.fileExists(atPath: expanded, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            analyzeState.error = "找不到这个文件夹：\(rawPath)。请检查路径后重试。"
            return
        }

        var state = analyzeState
        state.path = URL(fileURLWithPath: expanded).standardizedFileURL.path
        state.isLoading = true
        state.error = nil
        state.notice = nil
        state.report = nil
        analyzeState = state

        let result = await MoleRunner.run(
            engine: engine,
            arguments: ["analyze", "--json", state.path],
            timeout: 600,
            environment: ["MO_NO_OPLOG": "1"]
        )

        state = analyzeState
        state.isLoading = false
        let json = MDText.stripANSI(result.standardOutput)
        if let report = decodeJSON(AnalyzeReport.self, from: json) {
            state.report = report
            state.lastScan = Date()
            if result.timedOut {
                state.notice = result.errorDescription
            } else if result.exitCode != 0 {
                state.notice = result.errorDescription ?? "Mole 返回了状态 \(result.exitCode)，已保留可用结果。"
            } else {
                state.notice = nil
            }
        } else if result.timedOut || result.exitCode != 0 {
            state.error = result.errorDescription ?? "扫描没有完成。"
        } else {
            let detail = MDText.stripANSI(result.standardError).trimmingCharacters(in: .whitespacesAndNewlines)
            state.error = detail.isEmpty ? "Mole 没有返回可解析的扫描结果。" : detail
        }
        analyzeState = state
    }

    func analyzeParentDirectory() async {
        let current = analyzeState.path
        guard current != "/" else { return }
        let parent = URL(fileURLWithPath: current).deletingLastPathComponent().path
        await scanAnalyze(path: parent)
    }

    func selectAnalyzePath(_ path: String) {
        analyzeState.path = path
    }

    // MARK: - Uninstaller

    func loadInstalledApps(force: Bool = false) async {
        guard let engine, !uninstallState.appsLoading else { return }
        if uninstallState.appsLoaded && !force { return }
        uninstallState.appsLoading = true
        uninstallState.appsError = nil
        let result = await MoleRunner.run(
            engine: engine,
            arguments: ["uninstall", "--list"],
            timeout: 90,
            environment: ["MO_NO_OPLOG": "1"]
        )
        uninstallState.appsLoading = false
        if let apps = decodeJSON([InstalledApp].self, from: MDText.stripANSI(result.standardOutput)) {
            uninstallState.apps = apps
            uninstallState.appsLoaded = true
            uninstallState.appsError = nil
            if let selected = uninstallState.selectedID, !apps.contains(where: { $0.id == selected }) {
                uninstallState.selectedID = nil
            }
        } else {
            uninstallState.appsError = result.errorDescription ?? "无法读取已安装应用列表。"
        }
    }

    func selectAppForUninstall(_ app: InstalledApp?) {
        let newID = app?.id
        if uninstallState.selectedID != newID {
            uninstallState.preview = nil
            uninstallState.previewAt = nil
            uninstallState.previewName = nil
            uninstallState.previewError = nil
        }
        uninstallState.selectedID = newID
    }

    func previewUninstall() async {
        guard let engine, let app = uninstallState.selectedApp, !uninstallState.isPreviewing else { return }
        let appID = app.id
        uninstallState.isPreviewing = true
        uninstallState.previewError = nil
        uninstallState.preview = nil
        uninstallState.previewAt = nil
        uninstallState.previewName = app.displayName
        let result = await MoleRunner.run(
            engine: engine,
            arguments: ["uninstall", "--dry-run", "--keep-data", "--", app.invocationName],
            timeout: 300,
            environment: ["MO_NO_OPLOG": "1"]
        )
        uninstallState.isPreviewing = false
        // The user can pick another app while the read-only preview is running.
        // Never attach a late result to a different selection.
        guard uninstallState.selectedID == appID else { return }
        if MDText.normalizedOutput(result).isEmpty && !result.succeeded {
            uninstallState.previewError = result.errorDescription ?? "没有返回卸载预览。"
        } else {
            uninstallState.preview = result
            uninstallState.previewAt = Date()
            uninstallState.previewError = result.timedOut ? result.errorDescription : nil
        }
    }

    func continueUninstallInTerminal() async {
        guard let app = uninstallState.selectedApp else { return }
        await openInTerminal(
            arguments: ["uninstall", "--keep-data", "--", app.invocationName],
            title: "Mole · 卸载 \(app.displayName)"
        )
    }

    // MARK: - In-app uninstall

    /// Explains whether the currently previewed app can be safely handed to the
    /// in-app PTY flow. Homebrew casks and locations that need administrator
    /// writes remain on the existing Terminal path.
    func inAppUninstallEligibility(for app: InstalledApp?) -> InAppUninstallEligibility {
        guard let app else { return .blocked("请先在左侧选择要卸载的应用。") }
        guard let preview = uninstallState.preview,
              uninstallState.previewName == app.displayName,
              !uninstallState.isPreviewing else {
            return .blocked("请先生成这个应用最新的只读预览，再开始卸载。")
        }
        let normalized = MDText.normalizedOutput(preview)
        let lower = normalized.lowercased()
        if preview.timedOut || preview.exitCode != 0 {
            return .blocked("Mole 的预览进程没有成功结束，请重新预览或改用终端继续。")
        }
        if !lower.contains("files to be removed:") {
            return .blocked("当前预览没有可执行的移除计划，请重新预览后再试。")
        }
        if lower.contains("cannot be removed safely") || lower.contains("requires the official") || lower.contains("no matching applications found") {
            return .blocked("Mole 判定此应用不能安全卸载，请查看预览内容。")
        }
        if (app.source ?? "").lowercased().contains("brew") || lower.contains("[brew]") {
            return .blocked("Homebrew 管理的应用可能触发管理员授权，请在终端中继续卸载。")
        }
        guard let path = app.path, !path.isEmpty else {
            return .blocked("无法确认应用的位置，请在终端中继续卸载。")
        }
        if !FileManager.default.fileExists(atPath: path) {
            return .blocked("应用已不在此位置，请重新扫描应用列表。")
        }
        let parent = URL(fileURLWithPath: path).deletingLastPathComponent().path
        if !FileManager.default.isWritableFile(atPath: parent) {
            return .blocked("应用所在目录需要管理员写入权限，请在终端中继续卸载。")
        }
        return .allowedResult
    }

    func startInAppUninstall() async {
        guard let engine, let app = uninstallState.selectedApp else { return }
        let eligibility = inAppUninstallEligibility(for: app)
        guard eligibility.allowed else {
            alert = AlertMessage(title: "暂时无法在应用内卸载", message: eligibility.reason ?? "请重新生成预览后再试。")
            return
        }
        guard uninstallExecution == nil || uninstallExecution?.outcome != nil else { return }

        uninstallExecution = UninstallExecutionState(
            appName: app.displayName,
            appPath: app.path,
            appID: app.id,
            startedAt: Date(),
            stage: "正在启动 Mole 卸载引擎…"
        )

        // Once the native confirmation has been accepted, invalidate the
        // preview so the same plan cannot be executed twice accidentally.
        uninstallState.preview = nil
        uninstallState.previewAt = nil
        uninstallState.previewName = nil
        uninstallState.previewError = nil

        let outcome = await MoleUninstallRunner.run(
            engine: engine,
            app: app,
            timeout: uninstallTimeout,
            onUpdate: { [weak self] raw in
                self?.receiveUninstallUpdate(raw)
            }
        )
        let plain = MoleTerminalText.plainText(outcome.rawOutput)
        let localized = MoleLocalizer.uninstallText(plain)
        let wasSuccessful = uninstallOutcomeWasSuccessful(outcome, plain: plain)

        var execution = uninstallExecution ?? UninstallExecutionState(
            appName: app.displayName,
            appPath: app.path,
            appID: app.id,
            startedAt: Date()
        )
        execution.rawOutput = outcome.rawOutput
        execution.logText = localized
        execution.succeeded = wasSuccessful
        execution.outcome = outcome
        execution.finishedAt = Date()
        execution.stage = ""
        uninstallExecution = execution

        if wasSuccessful {
            // The outcome is already final, so late streaming callbacks can no
            // longer overwrite it while the lists and dashboard refresh.
            await loadInstalledApps(force: true)
            await refreshHistory()
            await refreshStatus(showLoading: false)
        }
    }

    private func receiveUninstallUpdate(_ raw: String) {
        guard var execution = uninstallExecution, execution.outcome == nil else { return }
        let plain = MoleTerminalText.plainText(raw)
        execution.rawOutput = raw
        execution.logText = MoleLocalizer.uninstallText(plain)
        execution.stage = uninstallStage(for: plain)
        uninstallExecution = execution
    }

    private func uninstallStage(for plain: String) -> String {
        let lower = plain.lowercased()
        if lower.contains("uninstall complete") || lower.contains("uninstall incomplete") {
            return "正在整理卸载结果…"
        }
        if lower.contains("uninstalling ") {
            return "Mole 正在移除应用与关联文件…"
        }
        if lower.contains("enter confirm"), lower.contains("cancel") {
            return "正在应用内确认，即将开始移除…"
        }
        if lower.contains("files to be removed") {
            return "Mole 正在核对预览中的文件…"
        }
        return "正在启动 Mole 卸载引擎…"
    }

    private func uninstallOutcomeWasSuccessful(_ outcome: UninstallRunOutcome, plain: String) -> Bool {
        guard outcome.exitCode == 0,
              outcome.didConfirm,
              !outcome.timedOut,
              !outcome.blockedByAdmin else { return false }
        let lower = plain.lowercased()
        guard lower.contains("uninstall complete"), !lower.contains("uninstall incomplete") else { return false }
        return !lower.contains("no applications were uninstalled") && !lower.contains("failed:")
    }

    func clearFinishedUninstallExecution() {
        guard uninstallExecution?.outcome != nil else { return }
        uninstallExecution = nil
    }

    // MARK: - Helpers

    private func decodeJSON<T: Decodable>(_ type: T.Type, from text: String) -> T? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let decoder = JSONDecoder()
        if let data = trimmed.data(using: .utf8),
           let value = try? decoder.decode(type, from: data) {
            return value
        }
        // A Go collector can print a harmless preamble. If so, decode the
        // outermost JSON value instead of rejecting otherwise useful data.
        if let first = trimmed.firstIndex(of: "{"),
           let last = trimmed.lastIndex(of: "}"),
           first < last {
            let slice = String(trimmed[first...last])
            if let data = slice.data(using: .utf8) { return try? decoder.decode(type, from: data) }
        }
        return nil
    }
}
