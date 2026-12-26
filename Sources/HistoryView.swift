import SwiftUI

private enum HistoryTab: String, CaseIterable, Identifiable {
    case sessions, deletions

    var id: String { rawValue }
    var title: String { self == .sessions ? "操作会话" : "删除明细" }
    var icon: String { self == .sessions ? "list.bullet.rectangle" : "trash" }
}

struct HistoryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var tab: HistoryTab = .sessions

    private var sessions: [HistorySession] { model.history?.sessionItems ?? [] }
    private var deletions: [HistoryDeletion] { model.history?.deletionItems ?? [] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                header
                if let error = model.historyError {
                    MDNoticeBanner(
                        text: error,
                        title: "活动记录读取提示",
                        style: .warning,
                        actionTitle: model.historyLoading ? nil : "重试",
                        action: model.historyLoading ? nil : { Task { await model.refreshHistory() } }
                    )
                }
                if model.history == nil && model.historyLoading {
                    MDLoadingBlock(title: "正在读取 Mole 活动记录…", detail: "记录来自本机的操作日志。")
                        .mdCard()
                } else {
                    summaryStrip
                    tabSelector
                    if tab == .sessions {
                        sessionsCard
                    } else {
                        deletionsCard
                    }
                    logLocations
                }
            }
            .padding(.top, 28)
            .padding(.horizontal, MDMetrics.pagePadding)
            .padding(.bottom, 30)
            .frame(maxWidth: MDMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color.mdCanvas)
        .task { await model.refreshHistory() }
    }

    private var header: some View {
        MDPageHeader(
            title: "活动记录",
            subtitle: "查看 Mole 记录的操作会话与删除明细"
        ) {
            HStack(spacing: 10) {
                if let updated = model.history?.sessionItems.first?.startedAt {
                    Text("最近会话 \(MDFormat.friendlyDate(updated))")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                MDRefreshButton(isLoading: model.historyLoading) {
                    Task {
                        await model.refreshHistory()
                        await model.refreshStatus(showLoading: false)
                    }
                }
            }
        }
    }

    private var summaryStrip: some View {
        HStack(spacing: 12) {
            HistoryStatCard(
                icon: "list.bullet.rectangle",
                tint: .mdBlue,
                background: .mdBlueBg,
                title: "操作会话",
                value: MDFormat.integer(sessions.count),
                detail: "最近读取到的会话"
            )
            HistoryStatCard(
                icon: "gearshape.2.fill",
                tint: .mdAccent,
                background: .mdMint,
                title: "记录的操作",
                value: MDFormat.integer(sessions.reduce(0) { $0 + ($1.operationCount ?? 0) }),
                detail: "含移除、重建、跳过等"
            )
            HistoryStatCard(
                icon: "trash.fill",
                tint: .mdAmber,
                background: .mdAmberBg,
                title: "删除明细",
                value: MDFormat.integer(deletions.count),
                detail: "移入废纸篓或直接删除"
            )
        }
    }

    private var tabSelector: some View {
        HStack(spacing: 4) {
            ForEach(HistoryTab.allCases) { item in
                let selected = tab == item
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) { tab = item }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: item.icon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(item.title)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        Text("\(item == .sessions ? sessions.count : deletions.count)")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(selected ? Color.mdAccent : Color.mdTertiary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(selected ? Color.mdMint : Color.mdCanvas))
                    }
                    .foregroundStyle(selected ? Color.mdInk : Color.mdSecondary)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(selected ? Color.white : Color.clear)
                            .shadow(color: Color.black.opacity(selected ? 0.06 : 0), radius: 5, x: 0, y: 2)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color(hex: "#EAEFEA"))
        )
    }

    private var sessionsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Mole 操作会话")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text("每次 Mole 执行清理、优化、卸载等操作时的会话摘要")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                Spacer()
                MDStatusPill(text: "只读日志", tint: .mdSecondary, background: .mdCanvas, systemImage: "lock.fill")
            }
            .padding(.bottom, 10)

            if sessions.isEmpty {
                MDEmptyHint(
                    systemName: "clock.arrow.circlepath",
                    title: "还没有操作会话",
                    message: "运行一次清理或优化后，Mole 会把会话摘要记录在本机。MoleDesk 的预览不会写入这里。"
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sessions.enumerated()), id: \.offset) { index, session in
                        SessionFullRow(session: session)
                        if index < sessions.count - 1 { MDHairline() }
                    }
                }
            }
        }
        .mdCard(padding: 18)
    }

    private var deletionsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("删除明细")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text("Mole 记录的移入废纸篓或直接删除的路径")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                Spacer()
                MDStatusPill(text: "最近 \(deletions.count) 条", tint: .mdSecondary, background: .mdCanvas)
            }
            .padding(.bottom, 10)

            if deletions.isEmpty {
                MDEmptyHint(
                    systemName: "trash",
                    title: "还没有删除明细",
                    message: "当 Mole 移动或删除文件后，这里会列出路径、方式与时间。"
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(deletions.enumerated()), id: \.offset) { index, deletion in
                        DeletionRow(deletion: deletion)
                        if index < deletions.count - 1 { MDHairline() }
                    }
                }
            }
        }
        .mdCard(padding: 18)
    }

    @ViewBuilder
    private var logLocations: some View {
        if let logs = model.history?.logs {
            VStack(alignment: .leading, spacing: 6) {
                Text("日志位置 · 只保存在这台 Mac")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color.mdSecondary)
                if let operations = logs.operations {
                    LogPathRow(label: "操作", path: operations)
                }
                if let deletions = logs.deletions {
                    LogPathRow(label: "删除", path: deletions)
                }
            }
            .padding(.horizontal, 2)
            .padding(.top, 2)
        }
    }
}

// MARK: - Cards

private struct HistoryStatCard: View {
    let icon: String
    let tint: Color
    let background: Color
    let title: String
    let value: String
    let detail: String

    var body: some View {
        HStack(spacing: 11) {
            MDSymbolBadge(systemName: icon, tint: tint, background: background, size: 36, iconSize: 14)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.mdSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(value)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .monospacedDigit()
                    Text(detail)
                        .font(.system(size: 9.5))
                        .foregroundStyle(Color.mdTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .mdCard(padding: 13, radius: 16)
    }
}

private struct SessionFullRow: View {
    let session: HistorySession

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            MDSymbolBadge(
                systemName: session.displayIcon,
                tint: session.displayTint,
                background: session.displayBackground,
                size: 37,
                iconSize: 14
            )
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    Text(session.displayTitle)
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text(session.commandToken)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.mdSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Color.mdCanvas))
                    if session.isClosed {
                        MDStatusPill(
                            text: (session.failedTasks ?? 0) > 0 ? "\(session.failedTasks ?? 0) 项失败" : "已结束",
                            tint: (session.failedTasks ?? 0) > 0 ? .mdRed : .mdAccent,
                            background: (session.failedTasks ?? 0) > 0 ? .mdRedBg : .mdMint
                        )
                    } else {
                        MDStatusPill(text: "未记录结束", tint: .mdAmber, background: .mdAmberBg)
                    }
                }
                Text(sessionTimeText)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.mdSecondary)
                let parts = actionSummary
                if !parts.isEmpty {
                    Text(parts.joined(separator: " · "))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.mdSecondary)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(nonzeroSize)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                    .monospacedDigit()
                Text("\(session.items ?? 0) 项")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.mdSecondary)
            }
        }
        .padding(.vertical, 10)
    }

    private var nonzeroSize: String {
        let value = session.size ?? "—"
        return value == "0B" ? "—" : value
    }

    private var sessionTimeText: String {
        let start = "开始 \(MDFormat.friendlyDate(session.startedAt))"
        if let ended = session.endedAt, !ended.isEmpty {
            return "\(start) · 结束 \(MDFormat.friendlyDate(ended))"
        }
        return start
    }

    private var actionSummary: [String] {
        guard let actions = session.actions else { return [] }
        var parts: [String] = []
        if let removed = actions.removed, removed > 0 { parts.append("移除 \(removed)") }
        if let trashed = actions.trashed, trashed > 0 { parts.append("移入废纸篓 \(trashed)") }
        if let rebuilt = actions.rebuilt, rebuilt > 0 { parts.append("重建 \(rebuilt)") }
        if let skipped = actions.skipped, skipped > 0 { parts.append("跳过 \(skipped)") }
        if let failed = actions.failed, failed > 0 { parts.append("失败 \(failed)") }
        if let other = actions.other, other > 0 { parts.append("其他 \(other)") }
        if parts.isEmpty, let count = session.operationCount, count > 0 { parts.append("\(count) 次操作") }
        return parts
    }
}

private struct DeletionRow: View {
    let deletion: HistoryDeletion

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            MDSymbolBadge(
                systemName: deletion.isTrash ? "trash.fill" : "trash.slash.fill",
                tint: deletion.isTrash ? .mdAmber : .mdRed,
                background: deletion.isTrash ? .mdAmberBg : .mdRedBg,
                size: 33,
                iconSize: 12.5
            )
            VStack(alignment: .leading, spacing: 5) {
                Text(deletion.path ?? "（日志未记录路径）")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(Color.mdInk)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 7) {
                    MDStatusPill(
                        text: deletion.modeTitle,
                        tint: deletion.isTrash ? .mdAmber : .mdRed,
                        background: deletion.isTrash ? .mdAmberBg : .mdRedBg
                    )
                    if !deletion.isSuccessful {
                        MDStatusPill(text: deletion.statusTitle, tint: .mdRed, background: .mdRedBg)
                    }
                    Text(MDFormat.friendlyDate(deletion.timestamp))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.mdSecondary)
                    if let kb = deletion.sizeKB, kb > 0 {
                        Text("· \(MDFormat.bytes(kb * 1024))")
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.mdSecondary)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 9)
    }
}

private struct LogPathRow: View {
    let label: String
    let path: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Text(label)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Color.mdAccent)
                .frame(width: 26, alignment: .leading)
            Text(MDFormat.abridgedPath(path))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Color.mdTertiary)
                .lineLimit(1)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }
}

private extension HistoryDeletion {
    var isSuccessful: Bool {
        let value = (status ?? "ok").lowercased()
        return value.isEmpty || value == "ok" || value == "success"
    }

    var isTrash: Bool {
        let value = (mode ?? "").lowercased()
        return value.contains("trash") || value == "recycle"
    }

    var modeTitle: String {
        let value = (mode ?? "").lowercased()
        if value.contains("trash") { return "移到废纸篓" }
        if value.contains("delete") || value.contains("remove") || value.contains("permanent") || value.contains("rm") {
            return "直接删除"
        }
        if value.contains("rebuild") || value.contains("rebuilt") { return "重建" }
        if value.contains("skip") { return "跳过" }
        return mode?.isEmpty == false ? mode! : "操作记录"
    }

    var statusTitle: String {
        let value = (status ?? "").lowercased()
        if value.isEmpty || value == "ok" || value == "success" { return "成功" }
        if value.contains("fail") { return "失败" }
        return status ?? "未知"
    }
}
