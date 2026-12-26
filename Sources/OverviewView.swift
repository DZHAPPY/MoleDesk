import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                notices
                if let status = model.status {
                    dashboard(status)
                } else if let error = model.statusError {
                    MDNoticeBanner(
                        text: error,
                        title: "暂时读不到实时状态",
                        style: .error,
                        actionTitle: "重试",
                        action: { Task { await model.refreshStatus(showLoading: true) } }
                    )
                    .mdCard(padding: 14)
                } else {
                    MDLoadingBlock(
                        title: "正在读取这台 Mac 的状态…",
                        detail: "Mole 正在收集 CPU、内存、磁盘和网络数据。"
                    )
                    .mdCard()
                }
            }
            .padding(.top, 28)
            .padding(.horizontal, MDMetrics.pagePadding)
            .padding(.bottom, 30)
            .frame(maxWidth: MDMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color.mdCanvas)
        .task { await model.refreshHistoryIfNeeded() }
    }

    private var header: some View {
        MDPageHeader(
            title: "总览",
            subtitle: subtitleText
        ) {
            HStack(spacing: 10) {
                if let updated = model.statusUpdated {
                    Text("更新于 \(MDFormat.clock(updated))")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                MDRefreshButton(isLoading: model.statusLoading) {
                    Task {
                        await model.refreshStatus(showLoading: true)
                        await model.refreshHistory()
                    }
                }
            }
        }
    }

    private var subtitleText: String {
        guard let status = model.status else {
            return "正在读取这台 Mac 的实时状态…"
        }
        var parts: [String] = []
        if let host = status.host, !host.isEmpty {
            parts.append(host.replacingOccurrences(of: ".local", with: ""))
        }
        if let hardware = status.hardware {
            if let model = hardware.model { parts.append(model) }
            if let os = hardware.osVersion { parts.append(os) }
        }
        return parts.isEmpty ? SidebarSection.overview.subtitle : parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var notices: some View {
        if let error = model.statusError, model.status != nil {
            MDNoticeBanner(
                text: error,
                title: "显示的是上一次成功读取的数据",
                style: .warning,
                actionTitle: "重试",
                action: { Task { await model.refreshStatus(showLoading: true) } }
            )
        }
        if let notice = model.statusNotice, !notice.isEmpty {
            MDNoticeBanner(
                text: notice,
                title: "Mole 状态提示",
                style: .info
            )
        }
    }

    @ViewBuilder
    private func dashboard(_ status: StatusSnapshot) -> some View {
        HStack(alignment: .top, spacing: 16) {
            HealthScoreCard(status: status)
                .frame(maxWidth: .infinity)
            DeviceCard(status: status)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)

        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 170), spacing: 14)],
            alignment: .leading,
            spacing: 14
        ) {
            MetricCard(
                title: "CPU 使用率",
                value: MDFormat.percent(status.cpu?.usage),
                detail: cpuDetail(status),
                progress: (status.cpu?.usage ?? 0) / 100,
                tint: tint(for: status.cpu?.usage ?? 0),
                icon: "cpu"
            )
            MetricCard(
                title: "内存占用",
                value: MDFormat.percent(status.memoryUsedPercent),
                detail: "\(MDFormat.bytes(status.memory?.used)) / \(MDFormat.bytes(status.memory?.total))",
                progress: (status.memoryUsedPercent ?? 0) / 100,
                tint: tint(for: status.memoryUsedPercent ?? 0),
                icon: "memorychip"
            )
            MetricCard(
                title: "磁盘空间",
                value: MDFormat.bytes(status.diskFreeBytes) + " 可用",
                detail: "已用 \(MDFormat.percent(status.diskUsedPercent)) · 共 \(MDFormat.bytes(status.primaryDisk?.total))",
                progress: (status.diskUsedPercent ?? 0) / 100,
                tint: .mdAccent,
                icon: "internaldrive.fill"
            )
            NetworkMetricCard(status: status)
        }

        HStack(alignment: .top, spacing: 16) {
            RecentActivityCard()
                .frame(maxWidth: .infinity)
            QuickActionsCard()
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)

        HStack(spacing: 7) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10.5, weight: .medium))
            Text("Mole 负责判定与执行；MoleDesk 只在本机呈现结果并请你确认。")
                .font(.system(size: 10.5))
        }
        .foregroundStyle(Color.mdTertiary)
        .padding(.leading, 2)
    }

    private func cpuDetail(_ status: StatusSnapshot) -> String {
        let cores = status.cpu?.logicalCPU ?? status.cpu?.coreCount
        let load = status.cpu?.load1
        var parts: [String] = []
        if let cores { parts.append("\(cores) 核") }
        if let load { parts.append(String(format: "负载 %.2f", load)) }
        return parts.isEmpty ? "实时采样" : parts.joined(separator: " · ")
    }

    private func tint(for value: Double) -> Color {
        if value >= 88 { return .mdRed }
        if value >= 70 { return .mdAmber }
        return .mdAccent
    }
}

// MARK: - Health and device cards

private struct HealthScoreCard: View {
    let status: StatusSnapshot

    var body: some View {
        HStack(spacing: 15) {
            ScoreRing(score: status.healthScore)
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Text("健康评分")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdSecondary)
                    Spacer(minLength: 0)
                    MDStatusPill(text: "实时", tint: .mdAccent, background: .mdMint, systemImage: "waveform.path.ecg")
                }
                Text(status.healthTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text("Mole 结合 CPU、内存、磁盘与系统负载综合计算。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.mdSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let uptime = status.uptime {
                    Label("已运行 \(uptime)", systemImage: "clock")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.mdSecondary)
                        .padding(.top, 1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .mdCard(padding: 17)
    }
}

private struct ScoreRing: View {
    let score: Int?

    var body: some View {
        let value = min(max(score ?? 0, 0), 100)
        ZStack {
            Circle()
                .stroke(Color.mdAccent.opacity(0.11), lineWidth: 10)
            Circle()
                .trim(from: 0, to: score == nil ? 0 : CGFloat(value) / 100)
                .stroke(
                    AngularGradient(
                        colors: [Color(hex: "#79D9B6"), Color.mdAccent, Color(hex: "#38C497")],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: Color.mdAccent.opacity(0.22), radius: 4, x: 0, y: 2)
            VStack(spacing: -2) {
                Text(score.map(String.init) ?? "—")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                    .monospacedDigit()
                Text("/ 100")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.mdSecondary)
            }
        }
        .frame(width: 112, height: 112)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("健康评分 \(score ?? 0)，满分 100")
    }
}

private struct DeviceCard: View {
    let status: StatusSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 11) {
                MDSymbolBadge(systemName: "laptopcomputer", tint: .mdBlue, background: .mdBlueBg, size: 36, iconSize: 15)
                VStack(alignment: .leading, spacing: 1) {
                    Text("这台 Mac")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdSecondary)
                    Text(status.hardware?.model ?? status.host ?? "Mac")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if let os = status.hardware?.osVersion {
                    MDStatusPill(text: os, tint: .mdBlue, background: .mdBlueBg)
                }
            }
            MDHairline()
            HStack(alignment: .top, spacing: 4) {
                DeviceFact(icon: "cpu", label: "芯片", value: status.hardware?.cpuModel ?? "—")
                DeviceFact(icon: "memorychip", label: "内存", value: status.hardware?.totalRam ?? MDFormat.bytes(status.memory?.total))
                DeviceFact(icon: "clock.arrow.circlepath", label: "运行时间", value: status.uptime ?? "—")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .mdCard(padding: 17)
    }
}

private struct DeviceFact: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .semibold))
                Text(label)
                    .font(.system(size: 10.5, weight: .medium))
            }
            .foregroundStyle(Color.mdSecondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.mdInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Metrics

private struct MetricCard: View {
    let title: String
    let value: String
    let detail: String
    let progress: Double
    let tint: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                MDSymbolBadge(systemName: icon, tint: tint, background: tint.opacity(0.11), size: 30, iconSize: 12)
                Spacer()
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.mdSecondary)
            }
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mdInk)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.top, 13)
            Text(detail)
                .font(.system(size: 10.5))
                .foregroundStyle(Color.mdSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.top, 4)
            Spacer(minLength: 13)
            MDProgressBar(value: progress, tint: tint, height: 6)
        }
        .frame(maxWidth: .infinity, minHeight: 133, alignment: .topLeading)
        .mdCard(padding: 14, radius: 17)
    }
}

private struct NetworkMetricCard: View {
    let status: StatusSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                MDSymbolBadge(systemName: "arrow.up.arrow.down", tint: .mdBlue, background: .mdBlueBg, size: 30, iconSize: 12)
                Spacer()
                Text("网络")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.mdSecondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: "arrow.down")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(Color.mdAccent)
                Text(MDFormat.speed(status.downloadSpeed))
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .padding(.top, 12)
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 9, weight: .bold))
                    Text(MDFormat.speed(status.uploadSpeed))
                }
                .foregroundStyle(Color.mdSecondary)
                if let ip = status.activeIP {
                    Text("· \(ip)")
                        .lineLimit(1)
                }
            }
            .font(.system(size: 10.5, weight: .medium))
            .padding(.top, 4)
            Spacer(minLength: 8)
            Text("实时收发速率")
                .font(.system(size: 10))
                .foregroundStyle(Color.mdTertiary)
        }
        .frame(maxWidth: .infinity, minHeight: 133, alignment: .topLeading)
        .mdCard(padding: 14, radius: 17)
    }
}

// MARK: - Recent activity and quick actions

private struct RecentActivityCard: View {
    @EnvironmentObject private var model: AppModel

    private var recent: [HistorySession] {
        Array((model.history?.sessionItems ?? []).prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                MDCardTitle(title: "最近活动", subtitle: "Mole 记录的清理与维护会话")
                Spacer(minLength: 8)
                Button("查看全部") {
                    model.section = .history
                }
                .buttonStyle(MDQuietButtonStyle())
            }
            if model.history == nil && model.historyLoading {
                MDLoadingBlock(title: "正在读取活动记录…")
            } else if recent.isEmpty {
                MDEmptyHint(
                    systemName: "clock.arrow.circlepath",
                    title: "还没有操作记录",
                    message: "完成一次清理或优化后，Mole 的会话摘要会显示在这里。"
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(recent.enumerated()), id: \.offset) { index, session in
                        SessionCompactRow(session: session)
                        if index < recent.count - 1 { MDHairline() }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .mdCard(padding: 18)
    }
}

private struct SessionCompactRow: View {
    let session: HistorySession

    var body: some View {
        HStack(spacing: 10) {
            MDSymbolBadge(
                systemName: session.displayIcon,
                tint: session.displayTint,
                background: session.displayBackground,
                size: 31,
                iconSize: 11.5
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(session.displayTitle)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text("\(MDFormat.friendlyDate(session.startedAt)) · \(session.items ?? 0) 项")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.mdSecondary)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 3) {
                if let size = session.size, !size.isEmpty, size != "0B" {
                    Text(size)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                }
                if (session.failedTasks ?? 0) > 0 {
                    MDStatusPill(text: "\(session.failedTasks ?? 0) 项失败", tint: .mdRed, background: .mdRedBg)
                } else if !session.isClosed {
                    MDStatusPill(text: "未记录结束", tint: .mdAmber, background: .mdAmberBg)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

private struct QuickActionsCard: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MDCardTitle(title: "快捷入口", subtitle: "常用功能，一步直达")
            VStack(spacing: 2) {
                QuickActionRow(
                    icon: "sparkles",
                    tint: .mdAccent,
                    background: .mdMint,
                    title: "生成清理预览",
                    detail: "先只读查看，再确认是否清理"
                ) { model.section = .clean }
                QuickActionRow(
                    icon: "chart.pie.fill",
                    tint: .mdBlue,
                    background: .mdBlueBg,
                    title: "分析磁盘空间",
                    detail: "查看哪些文件夹占用最多"
                ) { model.section = .analyze }
                QuickActionRow(
                    icon: "wrench.and.screwdriver.fill",
                    tint: .mdAmber,
                    background: .mdAmberBg,
                    title: "检查优化项目",
                    detail: "预览 Mole 可执行的维护任务"
                ) { model.section = .optimize }
                QuickActionRow(
                    icon: "shippingbox.fill",
                    tint: Color(hex: "#8058A8"),
                    background: Color(hex: "#F1EAF8"),
                    title: "更多工具",
                    detail: "卸载应用、安装包与项目产物"
                ) { model.section = .tools }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .mdCard(padding: 18)
    }
}

private struct QuickActionRow: View {
    let icon: String
    let tint: Color
    let background: Color
    let title: String
    let detail: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                MDSymbolBadge(systemName: icon, tint: tint, background: background, size: 30, iconSize: 11.5)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text(detail)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.mdSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(hovering ? tint : Color.mdTertiary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(hovering ? Color.mdCanvas : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeInOut(duration: 0.14), value: hovering)
    }
}
