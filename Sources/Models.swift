import Foundation

// MARK: - Navigation

enum SidebarSection: String, CaseIterable, Identifiable {
    case overview, clean, analyze, optimize, history, tools

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "总览"
        case .clean: return "智能清理"
        case .analyze: return "空间分析"
        case .optimize: return "优化维护"
        case .history: return "活动记录"
        case .tools: return "更多工具"
        }
    }

    var subtitle: String {
        switch self {
        case .overview: return "一眼掌握这台 Mac 的状态"
        case .clean: return "先看清单，再决定清理"
        case .analyze: return "用 Mole 找出占用空间的目录"
        case .optimize: return "刷新缓存、服务与系统维护任务"
        case .history: return "查看 Mole 记录的操作与删除明细"
        case .tools: return "卸载应用与更多 Mole 能力"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "square.grid.2x2.fill"
        case .clean: return "sparkles"
        case .analyze: return "chart.pie.fill"
        case .optimize: return "wrench.and.screwdriver.fill"
        case .history: return "clock.arrow.circlepath"
        case .tools: return "shippingbox.fill"
        }
    }
}

// MARK: - Engine

enum EngineOrigin: Equatable {
    case localInstall
    case bundled
    case override

    var label: String {
        switch self {
        case .localInstall: return "本机安装"
        case .bundled: return "内置引擎"
        case .override: return "自定义"
        }
    }

    var detail: String {
        switch self {
        case .localInstall: return "优先调用你在电脑上安装的 Mole"
        case .bundled: return "本机未检测到可用的 Mole，正在使用应用内置副本"
        case .override: return "通过 MOLEDESK_MOLE_PATH 指定的 Mole"
        }
    }
}

struct EngineInfo: Equatable {
    let executablePath: String
    let version: String
    let origin: EngineOrigin

    var displayPath: String { MDFormat.abridgedPath(executablePath) }
}

struct CommandResult: Identifiable {
    let id = UUID()
    let arguments: [String]
    let standardOutput: String
    let standardError: String
    let exitCode: Int32
    let startedAt: Date
    let duration: TimeInterval
    let timedOut: Bool

    var combinedOutput: String {
        let out = standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        let err = standardError.trimmingCharacters(in: .whitespacesAndNewlines)
        if out.isEmpty { return err }
        if err.isEmpty { return out }
        return out + "\n" + err
    }

    var succeeded: Bool { exitCode == 0 && !timedOut }

    var errorDescription: String? {
        if timedOut { return "Mole 运行超时，任务已停止。请稍后重试，或关闭正在占用磁盘的应用后再试。" }
        if exitCode == 0 { return nil }
        let detail = standardError.trimmingCharacters(in: .whitespacesAndNewlines)
        if detail.isEmpty { return "Mole 返回状态 \(exitCode)。" }
        return "Mole 返回状态 \(exitCode)：\(detail)"
    }
}

// MARK: - Mole status

struct HardwareInfo: Decodable {
    let model: String?
    let cpuModel: String?
    let totalRam: String?
    let diskSize: String?
    let osVersion: String?
    let refreshRate: String?

    enum CodingKeys: String, CodingKey {
        case model
        case cpuModel = "cpu_model"
        case totalRam = "total_ram"
        case diskSize = "disk_size"
        case osVersion = "os_version"
        case refreshRate = "refresh_rate"
    }
}

struct CPUInfo: Decodable {
    let usage: Double?
    let load1: Double?
    let load5: Double?
    let load15: Double?
    let coreCount: Int?
    let logicalCPU: Int?

    enum CodingKeys: String, CodingKey {
        case usage, load1, load5, load15
        case coreCount = "core_count"
        case logicalCPU = "logical_cpu"
    }
}

struct MemoryInfo: Decodable {
    let used: Int64?
    let total: Int64?
    let available: Int64?
    let usedPercent: Double?
    let swapUsed: Int64?
    let swapTotal: Int64?
    let cached: Int64?
    let pressure: String?

    enum CodingKeys: String, CodingKey {
        case used, total, available, cached, pressure
        case usedPercent = "used_percent"
        case swapUsed = "swap_used"
        case swapTotal = "swap_total"
    }
}

struct DiskInfo: Decodable {
    let mount: String?
    let device: String?
    let used: Int64?
    let total: Int64?
    let usedPercent: Double?
    let fstype: String?
    let external: Bool?
    let smartStatus: String?

    enum CodingKeys: String, CodingKey {
        case mount, device, used, total, fstype, external
        case usedPercent = "used_percent"
        case smartStatus = "smart_status"
    }
}

struct DiskIOInfo: Decodable {
    let readRate: Double?
    let writeRate: Double?

    enum CodingKeys: String, CodingKey {
        case readRate = "read_rate"
        case writeRate = "write_rate"
    }
}

struct NetworkInfo: Decodable {
    let name: String?
    let rxRate: Double?
    let txRate: Double?
    let ip: String?

    enum CodingKeys: String, CodingKey {
        case name, ip
        case rxRate = "rx_rate_mbs"
        case txRate = "tx_rate_mbs"
    }
}

struct MemoryPressureInfo: Decodable {
    let pressure: String?
}

struct StatusSnapshot: Decodable {
    let collectedAt: String?
    let host: String?
    let platform: String?
    let uptime: String?
    let uptimeSeconds: Double?
    let procs: Int?
    let hardware: HardwareInfo?
    let healthScore: Int?
    let healthScoreMsg: String?
    let cpu: CPUInfo?
    let memory: MemoryInfo?
    let disks: [DiskInfo]?
    let trashSize: Int64?
    let diskIO: DiskIOInfo?
    let network: [NetworkInfo]?
    let topProcesses: [TopProcess]?

    enum CodingKeys: String, CodingKey {
        case host, platform, uptime, procs, hardware, cpu, memory, disks, network
        case collectedAt = "collected_at"
        case uptimeSeconds = "uptime_seconds"
        case healthScore = "health_score"
        case healthScoreMsg = "health_score_msg"
        case trashSize = "trash_size"
        case diskIO = "disk_io"
        case topProcesses = "top_processes"
    }
}

struct TopProcess: Decodable, Identifiable {
    let pid: Int?
    let name: String?
    let cpu: Double?
    let cpuPercent: Double?
    let memory: Double?
    let memoryPercent: Double?

    var id: String { "\(pid ?? 0)-\(name ?? "")-\(cpu ?? 0)-\(memory ?? 0)" }
    var displayCPU: Double? { cpu ?? cpuPercent }
    var displayMemory: Double? { memory ?? memoryPercent }
}

extension StatusSnapshot {
    var primaryDisk: DiskInfo? {
        let all = disks ?? []
        return all.first(where: { ($0.mount ?? "") == "/" && ($0.external ?? false) == false })
            ?? all.first(where: { ($0.mount ?? "") == "/" })
            ?? all.first
    }

    var diskUsedPercent: Double? {
        guard let disk = primaryDisk else { return nil }
        if let value = disk.usedPercent { return min(max(value, 0), 100) }
        guard let used = disk.used, let total = disk.total, total > 0 else { return nil }
        return Double(used) / Double(total) * 100
    }

    var diskFreeBytes: Int64? {
        guard let disk = primaryDisk, let total = disk.total, let used = disk.used else { return nil }
        return max(0, total - used)
    }

    var memoryUsedPercent: Double? {
        guard let memory else { return nil }
        if let value = memory.usedPercent { return min(max(value, 0), 100) }
        guard let used = memory.used, let total = memory.total, total > 0 else { return nil }
        return Double(used) / Double(total) * 100
    }

    var downloadSpeed: Double {
        (network ?? []).reduce(0) { $0 + max(0, $1.rxRate ?? 0) }
    }

    var uploadSpeed: Double {
        (network ?? []).reduce(0) { $0 + max(0, $1.txRate ?? 0) }
    }

    var activeIP: String? {
        (network ?? []).compactMap(\.ip).first(where: { !$0.isEmpty })
    }

    var healthTitle: String {
        let message = (healthScoreMsg ?? "").lowercased()
        if message.contains("excellent") { return "状态优秀" }
        if message.contains("good") { return "状态良好" }
        if message.contains("fair") { return "状态一般" }
        if message.contains("poor") || message.contains("critical") { return "需要关注" }
        return healthScoreMsg ?? "实时健康评分"
    }

    var pressureTitle: String {
        switch (memory?.pressure ?? "").lowercased() {
        case "normal": return "内存压力正常"
        case "warning", "warn": return "内存压力偏高"
        case "critical": return "内存压力紧张"
        default: return "内存压力 —"
        }
    }

    var modelTitle: String {
        let model = hardware?.model ?? "Mac"
        let chip = hardware?.cpuModel ?? ""
        if chip.isEmpty { return model }
        return "\(model) · \(chip)"
    }
}

// MARK: - History

struct HistoryActionCounts: Decodable {
    let removed: Int?
    let trashed: Int?
    let skipped: Int?
    let failed: Int?
    let rebuilt: Int?
    let other: Int?
}

struct HistorySession: Decodable {
    let command: String?
    let runID: String?
    let attribution: String?
    let startedAt: String?
    let endedAt: String?
    let items: Int?
    let size: String?
    let operationCount: Int?
    let failedTasks: Int?
    let actions: HistoryActionCounts?

    enum CodingKeys: String, CodingKey {
        case command, attribution, items, size, actions
        case runID = "run_id"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case operationCount = "operation_count"
        case failedTasks = "failed_tasks"
    }

    var commandToken: String { command ?? "mole" }
    var isClosed: Bool { !(endedAt ?? "").isEmpty }
}

struct HistoryDeletion: Decodable {
    let timestamp: String?
    let mode: String?
    let status: String?
    let sizeKB: Int64?
    let path: String?

    enum CodingKeys: String, CodingKey {
        case timestamp, mode, status, path
        case sizeKB = "size_kb"
    }
}

struct MoleLogLocations: Decodable {
    let operations: String?
    let deletions: String?
}

struct HistoryReport: Decodable {
    let logs: MoleLogLocations?
    let limit: Int?
    let sessions: [HistorySession]?
    let deletions: [HistoryDeletion]?

    var sessionItems: [HistorySession] { sessions ?? [] }
    var deletionItems: [HistoryDeletion] { deletions ?? [] }
}

// MARK: - Analyze

struct AnalyzeEntry: Decodable, Identifiable {
    let scanStatus: String?
    let name: String?
    let path: String?
    let size: Int64?
    let isDir: Bool?
    let cleanable: Bool?

    enum CodingKeys: String, CodingKey {
        case name, path, size, cleanable
        case scanStatus = "scan_status"
        case isDir = "is_dir"
    }

    var id: String { path ?? name ?? UUID().uuidString }
    var displayName: String { name ?? (path.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "未命名") }
}

struct AnalyzeReport: Decodable {
    let scanStatus: String?
    let path: String?
    let overview: Bool?
    let entries: [AnalyzeEntry]?
    let largeFiles: [AnalyzeEntry]?
    let totalSize: Int64?
    let totalFiles: Int64?
    let durationMS: Int64?

    enum CodingKeys: String, CodingKey {
        case path, overview, entries
        case scanStatus = "scan_status"
        case largeFiles = "large_files"
        case totalSize = "total_size"
        case totalFiles = "total_files"
        case durationMS = "duration_ms"
    }

    var sortedEntries: [AnalyzeEntry] {
        (entries ?? []).sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    var scanTitle: String {
        switch (scanStatus ?? "").lowercased() {
        case "complete": return "扫描完整"
        case "partial": return "部分目录未能读取"
        case "unavailable": return "扫描不可用"
        default: return "扫描完成"
        }
    }
}

// MARK: - Installed apps

struct InstalledApp: Decodable, Identifiable, Equatable {
    let name: String?
    let bundleID: String?
    let source: String?
    let uninstallName: String?
    let path: String?
    let size: String?

    enum CodingKeys: String, CodingKey {
        case name, source, path, size
        case bundleID = "bundle_id"
        case uninstallName = "uninstall_name"
    }

    var id: String { "\(path ?? "")|\(uninstallName ?? name ?? "")" }
    var displayName: String { name ?? uninstallName ?? "未命名应用" }
    var invocationName: String { uninstallName ?? name ?? "" }
    var sourceTitle: String {
        switch (source ?? "").lowercased() {
        case "app": return "应用程序"
        case "brew", "homebrew": return "Homebrew"
        case "system": return "系统"
        default: return source ?? "应用"
        }
    }
}

// MARK: - Preview output

enum PreviewTone {
    case eligible, info, ok, skipped, review, warning, note
}

struct PreviewRow: Identifiable {
    let id = UUID()
    let rawLine: String
    let symbol: String
    let title: String
    let detail: String
    let tone: PreviewTone
}

struct PreviewSection: Identifiable {
    let id = UUID()
    let title: String
    let rows: [PreviewRow]
}

struct PreviewDocument {
    let action: MoleAction
    let sections: [PreviewSection]
    let preamble: [String]
    let headline: String
    let detailLine: String?
    let notes: [String]
    /// Localized free-form output. Used when Mole's output has no section
    /// markers (purge, or a plain no-results message), so the primary view
    /// does not fall back to English while the original is still available.
    let displayText: String
    let rawText: String

    var rowCount: Int { sections.reduce(0) { $0 + $1.rows.count } }
    var skippedCount: Int {
        sections.reduce(0) { partial, section in
            partial + section.rows.filter { $0.tone == .skipped }.count
        }
    }
}

enum MoleAction: String, CaseIterable, Identifiable, Hashable {
    case clean, optimize, installer, purge, slim

    var id: String { rawValue }

    static let directActions: [MoleAction] = [.clean, .optimize]
    static let toolActions: [MoleAction] = [.installer, .purge, .slim]

    var title: String {
        switch self {
        case .clean: return "智能清理"
        case .optimize: return "优化维护"
        case .installer: return "安装包清理"
        case .purge: return "项目构建产物"
        case .slim: return "应用瘦身"
        }
    }

    var shortTitle: String {
        switch self {
        case .clean: return "清理"
        case .optimize: return "优化"
        case .installer: return "安装包"
        case .purge: return "构建产物"
        case .slim: return "应用瘦身"
        }
    }

    var icon: String {
        switch self {
        case .clean: return "sparkles"
        case .optimize: return "wrench.and.screwdriver.fill"
        case .installer: return "shippingbox.fill"
        case .purge: return "hammer.fill"
        case .slim: return "arrow.down.right.and.arrow.up.left"
        }
    }

    var subtitle: String {
        switch self {
        case .clean: return "清理缓存、日志和由 Mole 判定可安全清理的文件"
        case .optimize: return "刷新 Finder、DNS 缓存，执行安全的系统维护任务"
        case .installer: return "查找下载、桌面和缓存里的 DMG、PKG、ZIP 等安装包"
        case .purge: return "查找 node_modules、target、build 等可重建的项目产物"
        case .slim: return "移除通用应用中的 Intel 代码，仅适用于 Apple 芯片 Mac"
        }
    }

    var terminalTitle: String {
        switch self {
        case .clean: return "Mole · 智能清理"
        case .optimize: return "Mole · 优化维护"
        case .installer: return "Mole · 安装包清理"
        case .purge: return "Mole · 项目构建产物"
        case .slim: return "Mole · 应用瘦身"
        }
    }

    var previewArguments: [String] { [rawValue, "--dry-run"] }
    var interactiveArguments: [String] { [rawValue] }
    var supportsDirectRun: Bool { self == .clean || self == .optimize }
    var supportsRichPreview: Bool { self == .clean || self == .optimize }
}

// MARK: - Output parsing

enum MDText {
    private static let ansiPatterns = [
        "\u{001B}\\[[0-?]*[ -/]*[@-~]",
        "\u{001B}\\][^\u{0007}]*(?:\u{0007}|\u{001B}\\\\)"
    ]

    static func stripANSI(_ text: String) -> String {
        var output = text
        for pattern in ansiPatterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(output.startIndex..<output.endIndex, in: output)
            output = regex.stringByReplacingMatches(in: output, options: [], range: range, withTemplate: "")
        }
        output = output.replacingOccurrences(of: "\r\n", with: "\n")
        output = output.replacingOccurrences(of: "\r", with: "\n")
        output = output.replacingOccurrences(of: "\u{000C}", with: "")
        return output
    }

    static func normalizedOutput(_ result: CommandResult) -> String {
        stripANSI(result.combinedOutput).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func firstMatch(_ pattern: String, in text: String, group: Int = 1) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines, .caseInsensitive]) else {
            return nil
        }
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: nsRange),
              match.numberOfRanges > group,
              let range = Range(match.range(at: group), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

enum PreviewParser {
    private static let symbolSet: Set<Character> = ["✓", "○", "◎", "⊙", "●", "✗", "⚠", "!", "-", "–", "•"]

    static func parse(_ result: CommandResult, action: MoleAction) -> PreviewDocument {
        let raw = MDText.normalizedOutput(result)
        let lines = raw.components(separatedBy: .newlines)
        var sections: [PreviewSection] = []
        var preamble: [String] = []
        var currentTitle: String?
        var currentRows: [PreviewRow] = []
        var collectingPreamble = true
        var reachedSummaryFooter = false

        func flushSection() {
            if let title = currentTitle, !currentRows.isEmpty {
                sections.append(PreviewSection(title: MoleLocalizer.sectionTitle(title), rows: currentRows))
            }
            currentRows = []
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            if isSeparator(trimmed) { continue }
            if trimmed.hasPrefix("➤") {
                flushSection()
                currentTitle = trimmed.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines)
                collectingPreamble = false
                continue
            }
            if collectingPreamble {
                preamble.append(trimmed)
            } else if currentTitle != nil {
                if reachedSummaryFooter { continue }
                if isSummaryFooter(trimmed) {
                    reachedSummaryFooter = true
                    continue
                }
                let row = parseRow(trimmed, action: action)
                if !row.title.isEmpty { currentRows.append(row) }
            }
        }
        flushSection()

        var allSections = sections
        if action == .installer, allSections.isEmpty {
            let rows = installerRows(from: raw)
            if !rows.isEmpty {
                allSections.append(PreviewSection(title: "发现的安装包", rows: rows))
            }
        }
        if action == .slim, allSections.isEmpty {
            let rows = slimRows(from: raw)
            if !rows.isEmpty {
                allSections.append(PreviewSection(title: "可瘦身的应用", rows: rows))
            }
        }

        let headline = makeHeadline(action: action, raw: raw, preamble: preamble, sections: allSections)
        let detail = makeDetail(action: action, raw: raw)
        let notes = makeNotes(raw: raw, preamble: preamble)

        return PreviewDocument(
            action: action,
            sections: allSections,
            preamble: preamble,
            headline: headline,
            detailLine: detail,
            notes: notes,
            displayText: MoleLocalizer.freeformOutput(raw, action: action),
            rawText: raw
        )
    }

    private static func isSeparator(_ line: String) -> Bool {
        let stripped = line.replacingOccurrences(of: " ", with: "")
        return stripped.count >= 4 && stripped.allSatisfy { $0 == "=" || $0 == "-" || $0 == "─" || $0 == "━" }
    }

    /// Summary/footer lines belong to the report header/footer, not to the
    /// preceding category. Keeping them out of `PreviewSection.rows` avoids
    /// English sentences appearing as if they were cleanup items.
    private static func isSummaryFooter(_ line: String) -> Bool {
        let lower = line.lowercased()
        let prefixes = [
            "dry run complete", "dry run incomplete",
            "potential space:", "would apply ", "would free ",
            "estimated space freed", "detailed file list:",
            "skipped in this preview", "run without --dry-run",
            "no artifacts were removed", "free space:",
            "some artifacts were skipped", "purge complete", "purge incomplete"
        ]
        return prefixes.contains(where: { lower.hasPrefix($0) })
    }

    private static func parseRow(_ line: String, action: MoleAction) -> PreviewRow {
        var text = line
        var symbol = "·"
        if let first = text.first, symbolSet.contains(first) {
            symbol = String(first)
            text = String(text.dropFirst()).trimmingCharacters(in: .whitespaces)
        }
        var title = text
        var detail = ""
        if let range = text.range(of: " · ") {
            title = String(text[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
            detail = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        let lower = text.lowercased()
        let tone: PreviewTone
        switch symbol {
        case "✓":
            tone = .ok
        case "○":
            if lower.contains("would clean") || lower.contains("would ") || lower.contains(" dry") {
                tone = .eligible
            } else {
                tone = .info
            }
        case "◎":
            tone = .skipped
        case "⊙":
            tone = .review
        case "✗", "⚠", "!":
            tone = .warning
        case "-", "–", "•":
            tone = .note
        default:
            if lower.contains("skipped") || lower.contains("not available") {
                tone = .skipped
            } else if lower.contains("failed") || lower.contains("could not") || lower.contains("not readable") {
                tone = .warning
            } else {
                tone = .note
            }
        }
        let localizedTitle = MoleLocalizer.rowTitle(title, action: action)
        let localizedDetail = detail.isEmpty ? "" : MoleLocalizer.detail(detail, action: action)
        return PreviewRow(rawLine: line, symbol: symbol, title: localizedTitle, detail: localizedDetail, tone: tone)
    }

    private static func installerRows(from raw: String) -> [PreviewRow] {
        let pattern = #"^[ \t]*(.+?)[ \t]{2,}([0-9.]+[ \t]*(?:KB|MB|GB|TB))[ \t]*\|[ \t]*(.+?)[ \t]*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines, .caseInsensitive]) else {
            return []
        }
        let nsRange = NSRange(raw.startIndex..<raw.endIndex, in: raw)
        return regex.matches(in: raw, options: [], range: nsRange).compactMap { match in
            guard match.numberOfRanges >= 4,
                  let nameRange = Range(match.range(at: 1), in: raw),
                  let sizeRange = Range(match.range(at: 2), in: raw),
                  let sourceRange = Range(match.range(at: 3), in: raw),
                  let fullRange = Range(match.range(at: 0), in: raw) else { return nil }
            let name = String(raw[nameRange]).trimmingCharacters(in: .whitespaces)
            let size = String(raw[sizeRange]).trimmingCharacters(in: .whitespaces)
            let source = String(raw[sourceRange]).trimmingCharacters(in: .whitespaces)
            return PreviewRow(
                rawLine: String(raw[fullRange]).trimmingCharacters(in: .whitespacesAndNewlines),
                symbol: "•",
                title: name,
                detail: "\(size) · \(MoleLocalizer.sourceLabel(source))",
                tone: .info
            )
        }
    }

    private static func slimRows(from raw: String) -> [PreviewRow] {
        let pattern = #"^[ \t]*(.+?)[ \t]{2,}([0-9.]+[ \t]*(?:KB|MB|GB|TB))[ \t]*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]) else {
            return []
        }
        let nsRange = NSRange(raw.startIndex..<raw.endIndex, in: raw)
        return regex.matches(in: raw, options: [], range: nsRange).compactMap { match in
            guard match.numberOfRanges >= 3,
                  let nameRange = Range(match.range(at: 1), in: raw),
                  let sizeRange = Range(match.range(at: 2), in: raw),
                  let fullRange = Range(match.range(at: 0), in: raw) else { return nil }
            let name = String(raw[nameRange]).trimmingCharacters(in: .whitespaces)
            // A real app row ends in a size. Header/summary lines with leading
            // bullets or prose do not match this shape, but keep a small guard
            // so an unexpected English heading is never shown as an app name.
            if name.lowercased().contains("dry run") || name.lowercased().contains("apps,") {
                return nil
            }
            let size = String(raw[sizeRange]).trimmingCharacters(in: .whitespaces)
            return PreviewRow(
                rawLine: String(raw[fullRange]).trimmingCharacters(in: .whitespacesAndNewlines),
                symbol: "○",
                title: name,
                detail: "可移除 \(size) 的 Intel 代码",
                tone: .info
            )
        }
    }

    private static func makeHeadline(action: MoleAction, raw: String, preamble: [String], sections: [PreviewSection]) -> String {
        switch action {
        case .clean:
            if let size = MDText.firstMatch("Potential space:\\s*([^\\n·]+)", in: raw) {
                return "预计可释放 \(size)"
            }
            if raw.lowercased().contains("no changes made") { return "预览完成，暂无可释放空间" }
        case .optimize:
            if let count = MDText.firstMatch("Would apply\\s+(\\d+)\\s+optimizations?", in: raw) {
                return "\(count) 项优化可执行"
            }
            if raw.lowercased().contains("no changes made") { return "预览完成，暂无待执行的优化" }
        case .installer:
            let count = raw.components(separatedBy: .newlines).filter { $0.contains(" | ") }.count
            if count > 0 { return "发现 \(count) 个安装包" }
            if raw.lowercased().contains("no installer") { return "没有发现安装包" }
        case .purge:
            if raw.lowercased().contains("no project") || raw.lowercased().contains("no artifacts") {
                return "没有发现可清理的构建产物"
            }
            if raw.lowercased().contains("dry run") { return "构建产物预览已生成" }
        case .slim:
            if raw.lowercased().contains("no apps with intel code") { return "没有需要瘦身的应用" }
            if let count = MDText.firstMatch("(\\d+)\\s+apps?,\\s+[^\\n]+?\\s+of Intel code", in: raw) {
                return "\(count) 个应用含 Intel 代码"
            }
            let appCount = sections.reduce(0) { $0 + $1.rows.count }
            if appCount > 0 { return "发现 \(appCount) 个包含 Intel 代码的应用" }
        }
        return "Mole 预览已生成"
    }

    private static func makeDetail(action: MoleAction, raw: String) -> String? {
        if action == .clean, let line = MDText.firstMatch("Potential space:\\s*([^\\n]+)", in: raw) {
            let parts = line.components(separatedBy: " · ")
            if parts.count > 1 {
                return MoleLocalizer.detail(parts.dropFirst().joined(separator: " · "), action: action)
            }
        }
        if action == .optimize, let line = MDText.firstMatch("(\\d+\\s+unchanged[^\\n]+)", in: raw) {
            return MoleLocalizer.optimizeStats(line)
        }
        if action == .slim, let size = MDText.firstMatch("\\d+\\s+apps?,\\s+([^\\n]+?)\\s+of Intel code", in: raw) {
            return "预计可移除 \(size) 的 Intel 代码"
        }
        return nil
    }

    private static func makeNotes(raw: String, preamble: [String]) -> [String] {
        var notes: [String] = []
        for line in preamble {
            let lower = line.lowercased()
            if lower.contains("need sudo") || lower.contains("requires sudo") || lower.contains("need admin") || lower.contains("requires admin") {
                let cleaned = cleanedNote(line)
                let localized = MoleLocalizer.note(cleaned)
                if !localized.isEmpty, !notes.contains(localized) { notes.append(localized) }
            }
        }
        for line in raw.components(separatedBy: .newlines) {
            let lower = line.lowercased()
            if lower.contains("could not") || lower.contains("failed to") || lower.contains("not readable") || lower.contains("skipped in this preview") {
                let cleaned = cleanedNote(line)
                let localized = MoleLocalizer.note(cleaned)
                if !localized.isEmpty, !notes.contains(localized) { notes.append(localized) }
            }
        }
        return Array(notes.prefix(4))
    }

    private static func cleanedNote(_ line: String) -> String {
        line
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "^[◎○✓!⚠●⊙\\-–•\\s]+", with: "", options: .regularExpression)
    }
}
