import Foundation

/// Translation layer for the human-readable text produced by Mole 1.78.0.
///
/// Mole has no localization interface and emits English CLI output. MoleDesk
/// keeps the engine output untouched (and still exposes the original English
/// under “英文原始输出”), while translating common labels, result rows,
/// warnings and summaries for the primary interface. Product names, bundle
/// IDs, paths, commands, file names and the usual technical acronyms remain
/// unchanged.
enum MoleLocalizer {
    // MARK: - Titles

    private static let sectionTitles: [String: String] = [
        "user essentials": "用户常用项",
        "app caches": "应用缓存",
        "browsers": "浏览器",
        "cloud & office": "云服务与办公",
        "developer tools": "开发者工具",
        "apps & utilities": "应用与实用工具",
        "virtualization": "虚拟机",
        "application support": "应用支持数据",
        "app leftovers": "应用残留",
        "apple silicon updates": "Apple Silicon 更新",
        "device backups & firmware": "设备备份与固件",
        "time machine": "时间机器备份",
        "large files": "大文件",
        "project artifacts": "项目构建产物",
        "finder cache refresh": "Finder 缓存刷新",
        "app state cleanup": "应用状态清理",
        "broken config repair": "损坏配置修复",
        "network cache refresh": "网络缓存刷新",
        "database optimization": "数据库优化",
        "prevent finder .ds_store": "防止 Finder 生成 .DS_Store",
        "legacy overrides": "旧版覆盖设置",
        "network stack refresh": "网络协议栈刷新",
        "permission repair": "权限修复",
        "spotlight optimization": "Spotlight 索引优化",
        "spotlight orphan rules": "Spotlight 孤立规则",
        "periodic maintenance": "定期维护",
        "shared file lists": "共享文件列表",
        "disk health": "磁盘健康检查",
        "login items": "登录项",
        "quarantine database cleanup": "隔离区数据库清理",
        "launch agents cleanup": "Launch Agents 清理",
        "notifications": "通知",
        "usage data": "使用数据",
        "performance diagnosis": "性能诊断"
    ]

    private static let rowTitles: [String: String] = [
        "nothing to clean": "无需清理",
        "user app cache": "用户应用缓存",
        "user app logs": "用户应用日志",
        "trash": "废纸篓",
        "maps geo tile cache": "地图地理瓦片缓存",
        "googleupdater crx cache": "GoogleUpdater CRX 缓存",
        "googleupdater old files": "GoogleUpdater 旧文件",
        "npm cache": "npm 缓存",
        "pnpm cache": "pnpm 缓存",
        "pip cache": "pip 缓存",
        "uv cache": "uv 缓存",
        "oh my zsh cache": "Oh My Zsh 缓存",
        "sentry crash reports": "Sentry 崩溃报告",
        "antigravity cache": "Antigravity 缓存",
        "simulator caches": "模拟器缓存",
        "vs code cache": "VS Code 缓存",
        "homebrew cache": "Homebrew 缓存",
        "zsh completion cache": "Zsh 补全缓存",
        "wetype dict update cache": "WeType 词典更新缓存",
        "application support logs/caches": "应用支持目录日志/缓存",
        "gradle caches": "Gradle 缓存",
        "kept for you to review": "保留供你复核",
        "quicklook thumbnails refreshed": "QuickLook 缩略图已刷新",
        "icon services cache rebuilt": "图标服务缓存已重建",
        "app saved states optimized": "应用保存状态已优化",
        "all preference files valid": "所有偏好设置文件均正常",
        "dns cache refreshed": "DNS 缓存已刷新",
        "no databases found to optimize": "未发现可优化的数据库",
        ".ds_store prevention enabled on network & usb volumes": "已为网络卷和 USB 卷启用 .DS_Store 防护",
        "no legacy app nap or disk-image overrides found": "未发现旧版 App Nap 或磁盘映像覆盖设置",
        "network stack already optimal": "网络协议栈已处于最佳状态",
        "user directory permissions repaired": "用户目录权限已修复",
        "user directory permissions already optimal": "用户目录权限已处于最佳状态",
        "file access issues resolved": "文件访问问题已解决",
        "spotlight index already optimal": "Spotlight 索引已处于最佳状态",
        "spotlight search rules already clean": "Spotlight 搜索规则已清理干净",
        "periodic maintenance skipped (not available on this macos version)": "已跳过定期维护（当前 macOS 版本不支持）",
        "shared file lists not readable (check directory permissions and full disk access)": "无法读取共享文件列表（请检查目录权限和“完全磁盘访问权限”）",
        "disk verify skipped": "已跳过磁盘验证",
        "failed to inspect login items": "无法检查登录项",
        "quarantine database already clean": "隔离区数据库已经干净",
        "launch agents all healthy": "Launch Agents 均正常",
        "login items all healthy": "登录项均正常",
        "notification center database is healthy": "通知中心数据库正常",
        "knowledge database is healthy": "知识数据库正常",
        "no sustained high-cpu bottleneck detected": "未发现持续的 CPU 高负载瓶颈"
    ]

    private static let notes: [String: String] = [
        "system caches need sudo, run sudo -v && mo clean --dry-run for full preview": "系统级缓存需要管理员权限；完整预览请先在“终端”运行 sudo -v && mo clean --dry-run",
        "cleanup preview file could not be written safely": "无法安全写入清理预览文件（可能缺少写入权限）",
        "shared file lists not readable (check directory permissions and full disk access)": "无法读取共享文件列表（请检查目录权限和“完全磁盘访问权限”）",
        "failed to inspect login items": "无法检查登录项"
    ]

    private static let markerSet: Set<Character> = ["○", "◎", "✓", "⊙", "●", "➤", "⚠", "!", "•", "-", "–"]

    // MARK: - Public API

    static func sectionTitle(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value = sectionTitles[trimmed.lowercased()] { return value }
        return genericTitle(trimmed)
    }

    static func rowTitle(_ input: String, action: MoleAction) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if let value = rowTitles[lower] { return value }

        // Row labels with a measured value in parentheses.
        let healthyPatterns: [(String, String)] = [
            (#"^login items all healthy \((.+)\)$"#, "登录项均正常（$1）"),
            (#"^notification center database is healthy \((.+)\)$"#, "通知中心数据库正常（$1）"),
            (#"^knowledge database is healthy \((.+)\)$"#, "知识数据库正常（$1）")
        ]
        for (pattern, template) in healthyPatterns {
            if regexMatches(pattern, in: trimmed) {
                var output = regexReplace(pattern, template, in: trimmed)
                output = regexReplace(#"\bchecked\b"#, "已检查", in: output)
                output = regexReplace(#"\((\d+) 已检查\)"#, "（已检查 $1 项）", in: output)
                output = output.replacingOccurrences(of: "(", with: "（").replacingOccurrences(of: ")", with: "）")
                return output
            }
        }

        return genericTitle(trimmed)
    }

    static func detail(_ input: String, action: MoleAction) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        var output = trimmed

        let exactPhrases: [(String, String)] = [
            (#"skipped,\s+grant Full Disk Access to your terminal"#, "已跳过：请为 MoleDesk 授予“完全磁盘访问权限”"),
            (#"skipped \(process state unknown\)"#, "已跳过（无法确认进程状态）"),
            (#"skipped \(not available on this macOS version\)"#, "已跳过（当前 macOS 版本不支持）"),
            (#"authorization check timed out, skipped cleanup"#, "授权检查超时，已跳过清理"),
            (#"scan incomplete, skipped cleanup"#, "扫描不完整，已跳过清理"),
            (#"time limit reached, skipped remaining items"#, "已达到时间上限，剩余项目已跳过"),
            (#"time limit reached, stopped cleanup"#, "已达到时间上限，已停止清理"),
            (#"removal timed out, stopped cleanup"#, "移除超时，已停止清理")
        ]
        for (pattern, replacement) in exactPhrases {
            output = regexReplace(pattern, replacement, in: output)
        }

        // Counts and sizes, before the generic word replacements below.
        let countedPatterns: [(String, String)] = [
            (#"(\d[\d,]*)\s+protected items?\b"#, "$1 个受保护项目"),
            (#"(\d[\d,]*)\s+old indexes?\b"#, "$1 个旧索引"),
            (#"(\d[\d,]*)\s+active executables?\b"#, "$1 个活动可执行文件"),
            (#"(\d[\d,]*)\s+items?\b"#, "$1 项"),
            (#"(\d[\d,]*)\s+files?\b"#, "$1 个文件"),
            (#"(\d[\d,]*)\s+folders?\b"#, "$1 个文件夹"),
            (#"(\d[\d,]*)\s+directories\b"#, "$1 个目录"),
            (#"(\d[\d,]*)\s+dirs?\b"#, "$1 个目录"),
            (#"(\d[\d,]*)\s+projects?\b"#, "$1 个项目"),
            (#"(\d[\d,]*)\s+apps?\b"#, "$1 个应用"),
            (#"(\d[\d,]*)\s+protected\b"#, "$1 项已保护"),
            (#"(\d[\d,]*)\s+skipped\b"#, "$1 项已跳过"),
            (#"(\d[\d,]*)\s+failed\b"#, "$1 项失败"),
            (#"(\d[\d,]*)\s+removed\b"#, "$1 项已移除"),
            (#"(\d[\d,]*)\s+cleaned\b"#, "$1 项已清理"),
            (#"(\d[\d,]*)\s+found\b"#, "发现 $1 项")
        ]
        for (pattern, replacement) in countedPatterns {
            output = regexReplace(pattern, replacement, in: output)
        }

        let phrases: [(String, String)] = [
            (#"\bwould clean\b"#, "可清理"),
            (#"\bwould free\b"#, "预计可释放"),
            (#"\bwould remove\b"#, "预计移除"),
            (#"\bdry\b"#, "（仅预览）"),
            (#"\balready optimal\b"#, "已处于最佳状态"),
            (#"\balready clean\b"#, "已经干净"),
            (#"\ball healthy\b"#, "均正常"),
            (#"\b(?:is|are) healthy\b"#, "正常"),
            (#"\brefreshed\b"#, "已刷新"),
            (#"\brebuilt\b"#, "已重建"),
            (#"\boptimized\b"#, "已优化"),
            (#"\brepaired\b"#, "已修复"),
            (#"\bresolved\b"#, "已解决"),
            (#"\bskipped\b"#, "已跳过"),
            (#"\bfailed\b"#, "失败"),
            (#"\bprotected\b"#, "已保护"),
            (#"\bcleaned\b"#, "已清理"),
            (#"\bremoved\b"#, "已移除"),
            (#"\bexecutable\(s\)\b"#, "个可执行文件"),
            (#"\bchecked\b"#, "已检查")
        ]
        for (pattern, replacement) in phrases {
            output = regexReplace(pattern, replacement, in: output)
        }

        output = regexReplace(#",\s+"#, "，", in: output)
        output = regexReplace(#"\s{2,}"#, " ", in: output)
        output = output.replacingOccurrences(of: " （", with: "（")
        output = output.replacingOccurrences(of: "（仅预览） " + "（仅预览）", with: "（仅预览）")
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func optimizeStats(_ input: String) -> String {
        var output = input
        output = regexReplace(#"(\d+)\s+unchanged\b"#, "$1 项无需改动", in: output)
        output = regexReplace(#"(\d+)\s+skipped\b"#, "$1 项已跳过", in: output)
        output = regexReplace(#"(\d+)\s+unavailable\b"#, "$1 项不可用", in: output)
        output = regexReplace(#"(\d+)\s+failed\b"#, "$1 项失败", in: output)
        output = output.replacingOccurrences(of: " | ", with: " · ")
        return output
    }

    static func note(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value = notes[trimmed.lowercased()] { return value }
        var output = trimmed
        output = regexReplace(#"^Skipped in this preview\s*[·:]\s*(.+)$"#, "本次预览跳过：$1", in: output)
        output = regexReplace(#"\bneed(?:s)? sudo\b"#, "需要管理员权限", in: output)
        output = regexReplace(#"\brequires? sudo\b"#, "需要管理员权限", in: output)
        output = regexReplace(#"\bneed(?:s)? admin(?:istrator)?\b"#, "需要管理员权限", in: output)
        output = regexReplace(#"\brequires? admin(?:istrator)?\b"#, "需要管理员权限", in: output)
        output = regexReplace(#"\bcould not\b"#, "无法", in: output)
        output = regexReplace(#"\bfailed to\b"#, "无法", in: output)
        output = regexReplace(#"\bnot readable\b"#, "无法读取", in: output)
        output = output.replacingOccurrences(of: "Full Disk Access", with: "“完全磁盘访问权限”")
        output = output.replacingOccurrences(of: "directory permissions", with: "目录权限")
        output = output.replacingOccurrences(of: "check ", with: "请检查 ")
        return output
    }

    static func freeformOutput(_ raw: String, action: MoleAction) -> String {
        raw.components(separatedBy: "\n").map { line in
            localizeMarkedLine(line) { body in
                switch action {
                case .purge: return translatePurgeBody(body)
                case .installer: return translateInstallerBody(body)
                case .slim: return translateSlimBody(body)
                case .clean, .optimize: return body
                }
            }
        }.joined(separator: "\n")
    }

    /// Localizes a `mole uninstall` dry-run preview or actual-run transcript.
    static func uninstallText(_ raw: String) -> String {
        var output = raw.components(separatedBy: "\n").map { line in
            localizeMarkedLine(line, bodyTranslator: translateUninstallBody)
        }.joined(separator: "\n")
        output = output.replacingOccurrences(of: ", including personal data", with: "，包含个人数据")
        output = output.replacingOccurrences(of: " [Running]", with: "（应用正在运行）")
        output = regexReplace(
            #"Remove (\d+) apps?,\s*([0-9.]+\s*(?:KB|MB|GB|TB))([^\n]*?)\s+Enter confirm, ESC cancel:"#,
            "已确认卸载 $1 个应用（约 $2）$3 · 已由你在应用内确认",
            in: output
        )
        output = output.replacingOccurrences(of: "Enter confirm, ESC cancel:", with: "已由你在应用内确认")
        output = output.replacingOccurrences(of: "Password:", with: "密码：")
        output = output.replacingOccurrences(of: "^C", with: "（已中断）")
        output = output.replacingOccurrences(of: "密码： （", with: "密码：（")
        output = output.replacingOccurrences(of: "上次使用：Today", with: "上次使用：今天")
        output = output.replacingOccurrences(of: "上次使用：Yesterday", with: "上次使用：昨天")
        output = regexReplace(#"(\d+(?:\.\d+)?\s*(?:KB|MB|GB|TB)):\s+"#, "$1：", in: output)
        return output
    }

    static func sourceLabel(_ source: String) -> String {
        switch source.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "downloads", "download": return "下载文件夹"
        case "desktop": return "桌面"
        case "documents", "document": return "文稿"
        case "homebrew": return "Homebrew 缓存"
        case "icloud": return "iCloud 云盘"
        case "mail": return "邮件"
        case "telegram": return "Telegram"
        case "applications", "apps": return "应用程序"
        case "defaults": return "默认位置"
        default: return source
        }
    }

    // MARK: - Line translation helpers

    private static func localizeMarkedLine(_ line: String, bodyTranslator: (String) -> String) -> String {
        let leadingCount = line.prefix(while: { $0 == " " }).count
        let leading = String(line.prefix(leadingCount))
        let content = String(line.dropFirst(leadingCount))
        guard !content.isEmpty else { return line }

        var marker = ""
        var rest = content
        if let first = rest.first, markerSet.contains(first) {
            marker = String(first)
            rest = String(rest.dropFirst())
            if rest.hasPrefix(" ") { rest.removeFirst() }
        }
        let translated = bodyTranslator(rest)
        if translated == rest { return line }
        let prefix = marker.isEmpty ? leading : leading + marker + " "
        return prefix + translated
    }

    private static func translatePurgeBody(_ body: String) -> String {
        var output = body
        let exact: [String: String] = [
            "DRY RUN MODE, No project artifacts will be removed": "只读预览：不会移除任何项目构建产物",
            "Purge Project Artifacts": "项目构建产物",
            "No items selected": "未选择任何项目",
            "No artifacts found to purge": "没有发现可清理的构建产物",
            "No artifacts could be prepared for review": "无法准备可复核的构建产物",
            "No artifacts were removed.": "没有移除任何构建产物。",
            "Dry run complete - no changes made": "只读预览完成，未修改任何文件",
            "Purge complete": "项目构建产物处理完成",
            "Purge incomplete": "项目构建产物处理未完成",
            "Some artifacts were skipped or could not be processed.": "部分产物已跳过或无法处理。"
        ]
        if let value = exact[output] { return value }

        output = output.replacingOccurrences(of: "[DRY RUN]", with: "[仅预览]")
        output = regexReplace(#"^Would free approximately:\s*(.*?)\s*\|\s*Items:\s*(\d+)\s*\|\s*Free:\s*(.+)$"#,
                              "预计可释放约 $1 · 项目：$2 · 可用空间：$3", in: output)
        output = regexReplace(#"^Estimated space freed:\s*(.*?)\s*\|\s*Items:\s*(\d+)\s*\|\s*Free:\s*(.+)$"#,
                              "已释放空间：$1 · 项目：$2 · 可用空间：$3", in: output)
        output = regexReplace(#"^Would free approximately:\s*(.+)$"#, "预计可释放约 $1", in: output)
        output = regexReplace(#"^Estimated space freed:\s*(.+)$"#, "已释放空间：$1", in: output)
        output = regexReplace(#"^Free space:\s*(.+)$"#, "可用空间：$1", in: output)
        output = regexReplace(#"\bItems:\s*(\d+)"#, "项目：$1", in: output)
        output = regexReplace(#"\bFree:\s*([^|]+)$"#, "可用空间：$1", in: output)
        output = regexReplace(#"^Could not measure (.+?); skipped$"#, "无法测量 $1；已跳过", in: output)
        output = regexReplace(#"^Skipped (.+?) \((.+)\)$"#, "已跳过 $1（$2）", in: output)
        output = regexReplace(#"^Skipped (.+)$"#, "已跳过 $1", in: output)
        return output
    }

    private static func translateInstallerBody(_ body: String) -> String {
        let output = body
        let exact: [String: String] = [
            "DRY RUN MODE, No installer files will be removed": "只读预览：不会移除任何安装包",
            "No installer files to clean": "没有需要清理的安装包",
            "Run mo installer in a terminal to choose files.": "请在终端中运行 mo installer 来选择文件。"
        ]
        if let value = exact[output] { return value }
        if output.contains(" | ") {
            let parts = output.components(separatedBy: " | ")
            if parts.count == 2 {
                return parts[0].trimmingCharacters(in: .whitespaces) + " | " + sourceLabel(parts[1])
            }
        }
        return output
    }

    private static func translateSlimBody(_ body: String) -> String {
        var output = body
        let exact: [String: String] = [
            "DRY RUN MODE, No apps will be changed": "只读预览：不会改动任何应用",
            "No apps with Intel code to remove": "没有需要移除的 Intel 代码"
        ]
        if let value = exact[output] { return value }
        output = regexReplace(#"^(\d+)\s+apps?,\s+(.+?)\s+of Intel code$"#, "$1 个应用，共 $2 的 Intel 代码", in: output)
        return output
    }

    private static func translateUninstallBody(_ body: String) -> String {
        var output = body
        let exact: [String: String] = [
            "DRY RUN MODE, No app files or settings will be modified": "只读预览：不会修改任何应用文件或设置",
            "DRY RUN MODE, No apps will be changed": "只读预览：不会改动任何应用",
            "This is a preview only. Nothing was moved or deleted.": "这里只是预览，没有移动或删除任何内容。",
            "Dry run complete; the list above is the plan and no apps were removed.": "只读预览完成：上面的清单就是执行计划，没有卸载任何应用。",
            "Files to be removed:": "将移除的文件：",
            "Personal data kept:": "保留的个人数据：",
            "Personal data kept": "保留的个人数据",
            "Personal data to remove:": "将移除的个人数据：",
            "Personal data to remove": "将移除的个人数据",
            "No matching applications found.": "没有找到匹配的应用。",
            "Uninstall complete": "卸载完成",
            "Uninstall incomplete": "卸载未完成",
            "Uninstall dry run complete": "只读预览完成",
            "No applications were uninstalled.": "没有卸载任何应用。",
            "Admin access denied": "管理员授权被拒绝",
            "Uninstall confirmation needs an interactive terminal; no apps were removed.": "卸载确认需要交互终端；未移除任何应用。",
            "Run mo uninstall from an interactive terminal, or use mo uninstall --list to inspect apps": "请在交互终端中运行 mo uninstall，或使用 mo uninstall --list 查看应用。",
            "no apps were removed": "未移除任何应用"
        ]
        if let value = exact[output] { return value }

        // Preview paths may be labelled with status prefixes.
        output = regexReplace(#"^System:\s*"#, "系统级：", in: output)
        output = regexReplace(#"^Review only:\s*"#, "仅供复核：", in: output)
        output = regexReplace(#"^(.+?) requires the official (.+) uninstaller$"#,
                              "$1 需要使用 $2 的官方卸载程序", in: output)

        output = regexReplace(#"^Matched (\d+) app\(s\):"#, "找到 $1 个应用：", in: output)
        output = regexReplace(#"^Selected (\d+) apps?:"#, "已选择 $1 个应用：", in: output)
        output = regexReplace(#"^Uninstalling\s+(.+?)(?:\.\.\.)?$"#, "正在卸载 $1…", in: output)
        output = regexReplace(#"\|\s*Last:\s*"#, "| 上次使用：", in: output)
        output = regexReplace(#"\b(\d+)\s*mo ago\b"#, "$1 个月前", in: output)
        output = regexReplace(#"\b(\d+)\s*y ago\b"#, "$1 年前", in: output)
        output = regexReplace(#"\b(\d+)\s*w ago\b"#, "$1 周前", in: output)
        output = regexReplace(#"\b(\d+)\s*d ago\b"#, "$1 天前", in: output)
        output = regexReplace(#"<1d ago"#, "不到 1 天前", in: output)
        output = regexReplace(#"\bago\b"#, "前", in: output)

        output = regexReplace(#"^Removed (\d+) apps?\b"#, "已移除 $1 个应用", in: output)
        output = regexReplace(#"^Would remove (\d+) apps?\b"#, "将移除 $1 个应用", in: output)
        output = regexReplace(#"^Could not remove (\d+) apps?\b"#, "无法移除 $1 个应用", in: output)
        output = regexReplace(#"^Failed:\s*"#, "失败：", in: output)
        output = regexReplace(#"\bcould not be removed\b"#, "无法移除", in: output)
        output = regexReplace(#"\bis still running\b"#, "仍在运行", in: output)
        output = regexReplace(#"\bpermission denied\b"#, "权限不足", in: output)
        output = regexReplace(#"\bfreed\b"#, "释放", in: output)
        output = regexReplace(#"^Kept (\d+) system-level paths?, which Mole never removes"#, "保留了 $1 个系统级路径（Mole 从不移除）", in: output)
        output = regexReplace(#"^Kept (\d+) system-level paths?"#, "保留了 $1 个系统级路径", in: output)

        let phrases: [String: String] = [
            "System extensions may remain after removal:": "卸载后可能仍保留系统扩展：",
            "Check System Settings > General > Login Items & Extensions to remove leftover extensions": "请在“系统设置 > 通用 > 登录项与扩展”中移除残留扩展",
            "Still running during uninstall, files removed but process kept alive:": "卸载时应用仍在运行：文件已移除，但进程仍保留：",
            "Quit the app to free its in-memory copy; reinstalling before quitting may behave oddly": "退出应用以释放其内存副本；退出前重新安装可能表现异常",
            "Admin required to uninstall selected apps": "卸载所选应用需要管理员权限",
            "Admin required for system apps:": "卸载系统应用需要管理员权限：",
            "Admin required for Homebrew casks:": "卸载 Homebrew cask 需要管理员权限：",
            "cannot be removed safely by Mole from this location": "无法由 Mole 从此位置安全移除",
            "Move it to Trash in Finder; Mole left protected containers and app data untouched": "请在 Finder 中将它移到废纸篓；Mole 未修改受保护的容器和应用数据",
            "Steam launcher only; game files managed by Steam are not included": "仅处理 Steam 启动器；Steam 管理的游戏文件不包含在内",
            "Leftovers kept (scan timed out)": "已保留关联残留（扫描超时）",
            "The uninstall scan timed out before finishing; nothing was removed": "卸载扫描在完成前超时；没有移除任何内容",
            "Background item still running for": "后台项目仍在运行："
        ]
        for (english, chinese) in phrases where output.contains(english) {
            output = output.replacingOccurrences(of: english, with: chinese)
        }
        return output
    }

    // MARK: - Generic title translation

    private static let titlePatterns: [(String, String)] = [
        (#"\bhelp system\b"#, "帮助系统"),
        (#"\bgeo tile\b"#, "地理瓦片"),
        (#"\bdict update\b"#, "词典更新"),
        (#"\bcompletion\b"#, "补全"),
        (#"\bcrash reports?\b"#, "崩溃报告"),
        (#"\bold versions?\b"#, "旧版本"),
        (#"\bold files?\b"#, "旧文件"),
        (#"\bold indexes?\b"#, "旧索引"),
        (#"\btemp(?:orary)? files?\b"#, "临时文件"),
        (#"\bcaches?\b"#, "缓存"),
        (#"\blogs?\b"#, "日志"),
        (#"\buser app\b"#, "用户应用"),
        (#"\bapplication support\b"#, "应用支持目录"),
        (#"\bsimulator\b"#, "模拟器"),
        (#"\bdevice data\b"#, "设备数据"),
        (#"\bbuild products?\b"#, "构建产物"),
        (#"\bdocumentation\b"#, "文档"),
        (#"\bunused dependencies\b"#, "未使用的依赖"),
        (#"\bdependencies\b"#, "依赖"),
        (#"\bcleanup\b"#, "清理"),
        (#"\blinks?\b"#, "链接"),
        (#"\borphaned\b"#, "孤立"),
        (#"\bsystem services?\b"#, "系统服务"),
        (#"\bservices?\b"#, "服务"),
        (#"\bautoremove\b"#, "自动移除"),
        (#"\bpreview\b"#, "预览"),
        (#"\bdownloads?\b"#, "下载"),
        (#"\bstale\b"#, "过期"),
        (#"\bupdates?\b"#, "更新"),
        (#"\bversions?\b"#, "版本"),
        (#"\bextensions?\b"#, "扩展"),
        (#"\bfiles?\b"#, "文件"),
        (#"\bleftovers?\b"#, "残留"),
        (#"\bbytecode\b"#, "字节码"),
        (#"\bderiveddata\b"#, "派生数据"),
        (#"\bnotification center\b"#, "通知中心"),
        (#"\bnotification\b"#, "通知"),
        (#"\bdatabases?\b"#, "数据库"),
        (#"\bpermissions?\b"#, "权限"),
        (#"\bissues?\b"#, "问题"),
        (#"\blogin items?\b"#, "登录项"),
        (#"\bvalid\b"#, "正常"),
        (#"\benabled\b"#, "已启用"),
        (#"\bchecked\b"#, "已检查"),
        (#"\bhealthy\b"#, "正常")
    ]

    private static func genericTitle(_ input: String) -> String {
        guard !input.isEmpty else { return input }
        var output = input
        let placeholder = "\u{0001}"
        output = regexReplace(#"\bService Worker\b"#, placeholder, in: output)
        for (pattern, replacement) in titlePatterns {
            output = regexReplace(pattern, replacement, in: output)
        }
        output = output.replacingOccurrences(of: placeholder, with: "Service Worker")
        output = regexReplace(#"\s{2,}"#, " ", in: output)
        return output
    }

    // MARK: - Regex helpers

    private static func regexMatches(_ pattern: String, in text: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return false }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }

    private static func regexReplace(_ pattern: String, _ template: String, in text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: template)
    }
}
