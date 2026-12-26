import SwiftUI

struct CleanView: View {
    var body: some View {
        OperationWorkspace(action: .clean)
    }
}

struct OptimizeView: View {
    var body: some View {
        OperationWorkspace(action: .optimize)
    }
}

private struct OperationWorkspace: View {
    @EnvironmentObject private var model: AppModel
    let action: MoleAction

    var body: some View {
        let state = model.state(for: action)
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                MDPageHeader(title: action.title, subtitle: action.subtitle) {
                    if let engine = model.engine {
                        MDStatusPill(
                            text: "Mole \(engine.version)",
                            tint: .mdAccent,
                            background: .mdMint,
                            systemImage: "checkmark.seal.fill"
                        )
                    }
                }

                if state.isRunning {
                    RunningCard(action: action, startedAt: state.runStartedAt ?? Date())
                } else if let execution = state.execution {
                    ExecutionResultView(action: action, result: execution, runError: state.runError)
                } else if let preview = state.preview {
                    PreviewReportView(
                        action: action,
                        result: preview,
                        previewAt: state.previewAt,
                        isRefreshing: state.isPreviewing,
                        previewError: state.previewError,
                        rerun: { Task { await model.preview(action) } },
                        run: { Task { await model.run(action) } }
                    )
                } else if state.isPreviewing {
                    ScanningCard(action: action)
                } else {
                    OperationHeroCard(action: action) {
                        Task { await model.preview(action) }
                    }
                    if let error = state.previewError {
                        MDNoticeBanner(
                            text: error,
                            title: "预览没有完成",
                            style: .error,
                            actionTitle: "重试",
                            action: { Task { await model.preview(action) } }
                        )
                    }
                }

                footer
            }
            .padding(.top, 28)
            .padding(.horizontal, MDMetrics.pagePadding)
            .padding(.bottom, 30)
            .frame(maxWidth: MDMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color.mdCanvas)
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10.5, weight: .medium))
            Text("Mole 负责判定与执行；MoleDesk 不会绕过 Mole 的保护规则或你设置的白名单。")
                .font(.system(size: 10.5))
            Spacer(minLength: 10)
            Button("在终端中运行交互版") {
                Task { await model.continueInTerminal(action) }
            }
            .buttonStyle(MDQuietButtonStyle(tint: .mdSecondary))
            .help("在系统终端中打开 Mole 的完整交互界面")
        }
        .foregroundStyle(Color.mdTertiary)
        .padding(.horizontal, 2)
    }
}

// MARK: - Intro and running states

private struct OperationHeroCard: View {
    let action: MoleAction
    let actionHandler: () -> Void
    @State private var hovering = false

    private var tint: Color { action == .clean ? .mdAccent : .mdAmber }

    private var title: String {
        action == .clean ? "先看清单，再决定清理" : "看看这次优化会改变什么"
    }

    private var bodyText: String {
        if action == .clean {
            return "Mole 会扫描缓存、日志、废纸篓等由它判定可安全清理的项目。先只读预览，确认后才会执行；Mole 的保护规则和你的白名单始终生效。"
        }
        return "Mole 会检查 Finder、DNS、数据库等维护任务。预览只读；真正执行时，部分任务可能通过系统对话框请求管理员授权。"
    }

    var body: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 7) {
                    MDStatusPill(
                        text: "只读预览",
                        tint: tint,
                        background: tint.opacity(0.13),
                        systemImage: "eye.fill"
                    )
                    MDStatusPill(text: "由 Mole 判定", tint: .mdSecondary, background: Color.white.opacity(0.7))
                }
                Text(title)
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(bodyText)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color.mdInk.opacity(0.68))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 560, alignment: .leading)
                Button(action: actionHandler) {
                    HStack(spacing: 7) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12, weight: .semibold))
                        Text(action == .clean ? "生成清理预览" : "生成优化预览")
                    }
                }
                .buttonStyle(MDPrimaryButtonStyle(tint: tint))
                .padding(.top, 4)
            }
            Spacer(minLength: 8)
            ZStack {
                Circle()
                    .fill(tint.opacity(0.10))
                    .frame(width: 138, height: 138)
                Circle()
                    .stroke(tint.opacity(0.14), lineWidth: 1)
                    .frame(width: 112, height: 112)
                MDSymbolBadge(
                    systemName: action.icon,
                    tint: tint,
                    background: Color.white.opacity(0.85),
                    size: 76,
                    iconSize: 30
                )
                .shadow(color: tint.opacity(0.16), radius: 18, x: 0, y: 8)
            }
            .frame(width: 150, height: 150)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    colors: [tint.opacity(0.115), Color.white, Color.white.opacity(0.93)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(tint.opacity(0.07))
                    .frame(width: 260, height: 260)
                    .offset(x: 70, y: -118)
                    .blur(radius: 4)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .stroke(tint.opacity(0.13), lineWidth: 1)
        )
        .shadow(color: Color(hex: "#183A2C").opacity(0.05), radius: 16, x: 0, y: 6)
    }
}

private struct ScanningCard: View {
    let action: MoleAction

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill((action == .clean ? Color.mdAccent : Color.mdAmber).opacity(0.11))
                    .frame(width: 58, height: 58)
                ProgressView()
                    .controlSize(.small)
            }
            VStack(alignment: .leading, spacing: 7) {
                Text(action == .clean ? "Mole 正在生成只读清理预览…" : "Mole 正在检查可执行的优化…")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(scanDetail)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mdSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .semibold))
                    Text("当前阶段不会删除文件，也不会修改系统设置。")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Color.mdAccent)
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
        .mdCard(padding: 22)
    }

    private var scanDetail: String {
        if action == .clean {
            return "正在扫描可由 Mole 安全清理的缓存、日志与遗留文件，通常需要十余秒；磁盘繁忙时会更久。你可以继续使用电脑，但请不要关闭 MoleDesk。"
        }
        return "Mole 正在收集系统信息并检查维护任务，通常几秒即可完成。"
    }
}

private struct RunningCard: View {
    let action: MoleAction
    let startedAt: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.mdMint)
                        .frame(width: 58, height: 58)
                    ProgressView()
                        .controlSize(.small)
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(action == .clean ? "Mole 正在清理…" : "Mole 正在执行优化…")
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.mdInk)
                        Text(elapsedText(now: context.date))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.mdAccent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.mdMint))
                    }
                    Text(runDetail)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.mdSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 9.5))
                        Text("请保持 MoleDesk 打开。任务结束后，结果会显示在这里并写入 Mole 活动记录。")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(Color.mdTertiary)
                    .padding(.top, 3)
                }
                Spacer(minLength: 0)
            }
        }
        .mdCard(padding: 22)
    }

    private var runDetail: String {
        if action == .clean {
            return "Mole 正在按它内置的安全规则与保护名单执行清理。若当前没有可用的管理员授权，Mole 会自动跳过需要管理员权限的系统级缓存。"
        }
        return "Mole 正在执行预览中可用的维护任务。部分任务可能会弹出系统对话框请求管理员授权；若取消授权，Mole 会跳过需要权限的项目。MoleDesk 不会读取或保存你的密码。"
    }

    private func elapsedText(now: Date) -> String {
        let elapsed = max(0, Int(now.timeIntervalSince(startedAt)))
        let minutes = elapsed / 60
        let seconds = elapsed % 60
        return minutes > 0 ? String(format: "%d:%02d", minutes, seconds) : "\(seconds) 秒"
    }
}

// MARK: - Preview report

private struct PreviewReportView: View {
    @EnvironmentObject private var model: AppModel
    let action: MoleAction
    let result: CommandResult
    let previewAt: Date?
    let isRefreshing: Bool
    let previewError: String?
    let rerun: () -> Void
    let run: () -> Void

    @State private var showRaw = false
    @State private var showConfirmation = false

    private var document: PreviewDocument {
        PreviewParser.parse(result, action: action)
    }

    private var tint: Color { action == .clean ? .mdAccent : .mdAmber }

    var body: some View {
        let doc = document

        VStack(alignment: .leading, spacing: 15) {
            summaryCard(doc)

            if let previewError, !previewError.isEmpty {
                MDNoticeBanner(text: previewError, title: "预览提示", style: .warning)
            }
            if result.exitCode != 0 && !result.timedOut {
                MDNoticeBanner(
                    text: "Mole 的预览进程返回了状态 \(result.exitCode)，但下方保留了它已返回的内容。请先查看原始输出中的跳过或失败原因。",
                    title: "预览中有需要留意的项目",
                    style: .warning
                )
            }
            ForEach(doc.notes, id: \.self) { note in
                MDNoticeBanner(text: note, style: .warning)
            }

            if doc.sections.isEmpty {
                MDTerminalOutput(text: doc.displayText)
            } else {
                ForEach(doc.sections) { section in
                    PreviewSectionCard(section: section)
                }
            }

            rawOutput(doc)
        }
    }

    private func summaryCard(_ doc: PreviewDocument) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 13) {
                MDSymbolBadge(
                    systemName: action.icon,
                    tint: tint,
                    background: tint.opacity(0.12),
                    size: 48,
                    iconSize: 19
                )
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        MDStatusPill(
                            text: "只读预览 · 未改动文件",
                            tint: .mdAccent,
                            background: .mdMint,
                            systemImage: "checkmark.shield.fill"
                        )
                        if isRefreshing {
                            MDStatusPill(text: "正在刷新…", tint: .mdBlue, background: .mdBlueBg, systemImage: "arrow.clockwise")
                        }
                    }
                    Text(doc.headline)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    if let detail = doc.detailLine {
                        Text(detail)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.mdSecondary)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Mole 只读预览")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.mdSecondary)
                    Text(MDFormat.clock(previewAt))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.mdTertiary)
                }
            }

            MDHairline()

            HStack(spacing: 9) {
                Button(action: rerun) {
                    HStack(spacing: 6) {
                        if isRefreshing {
                            ProgressView().controlSize(.small).scaleEffect(0.7)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        Text("重新扫描")
                    }
                }
                .buttonStyle(MDSecondaryButtonStyle())
                .disabled(isRefreshing)

                Spacer(minLength: 8)

                if action == .clean {
                    Button {
                        showConfirmation = true
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "trash.slash.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text("确认并清理…")
                        }
                    }
                    .buttonStyle(MDDestructiveButtonStyle())
                    .disabled(isRefreshing)
                } else {
                    Button {
                        showConfirmation = true
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text("确认并优化…")
                        }
                    }
                    .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
                    .disabled(isRefreshing)
                }
            }
        }
        .mdCard(padding: 19)
        .alert(confirmationTitle, isPresented: $showConfirmation) {
            Button("取消", role: .cancel) {}
            if action == .clean {
                Button("确认清理", role: .destructive) { run() }
            } else {
                Button("确认优化") { run() }
            }
        } message: {
            Text(confirmationMessage)
        }
    }

    private var confirmationTitle: String {
        action == .clean ? "开始清理？" : "开始执行优化？"
    }

    private var confirmationMessage: String {
        if action == .clean {
            return "Mole 将按当前保护名单永久删除它判定可清理的缓存、日志等；Mole clean 默认也会清空废纸篓。若当前没有可用的管理员授权，Mole 会自动跳过系统级缓存。\n\n请确认上方预览无误后再继续。"
        }
        return "Mole 将执行预览中可用的维护任务。部分任务可能会通过系统对话框请求管理员授权；取消授权时，Mole 会跳过需要权限的项目。MoleDesk 不会读取或保存你的密码。"
    }

    @ViewBuilder
    private func rawOutput(_ doc: PreviewDocument) -> some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.16)) { showRaw.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: showRaw ? "chevron.down" : "chevron.right")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 12)
                    Text("Mole 英文原始输出")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                    Text("\(result.arguments.dropFirst().joined(separator: " "))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(Color.mdSecondary)
                }
                .foregroundStyle(Color.mdInk)
                .padding(.vertical, 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer()
            if showRaw {
                Button("复制英文原文") { MDClipboard.copy(doc.rawText) }
                    .buttonStyle(MDQuietButtonStyle())
            }
        }
        .padding(.horizontal, 2)
        if showRaw {
            MDTerminalOutput(text: doc.rawText, maxHeight: 330)
                .transition(.opacity)
        }
    }
}

struct PreviewSectionCard: View {
    let section: PreviewSection

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(section.title)
                    .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Spacer()
                Text("\(section.rows.count) 项")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.mdTertiary)
            }
            .padding(.bottom, 6)
            VStack(spacing: 0) {
                ForEach(Array(section.rows.enumerated()), id: \.element.id) { index, row in
                    PreviewRowView(row: row)
                    if index < section.rows.count - 1 {
                        MDHairline().padding(.leading, 36)
                    }
                }
            }
        }
        .mdCard(padding: 16, radius: 17)
    }
}

struct PreviewRowView: View {
    let row: PreviewRow

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                Circle()
                    .fill(row.tone.background)
                    .frame(width: 26, height: 26)
                Text(row.symbol)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(row.tone.tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.mdInk)
                    .fixedSize(horizontal: false, vertical: true)
                if !row.detail.isEmpty {
                    Text(row.detail)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.mdSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if row.tone == .skipped || row.tone == .review || row.tone == .warning || row.tone == .eligible {
                MDStatusPill(text: row.tone.statusTitle, tint: row.tone.tint, background: row.tone.background)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Actual run result

private struct ExecutionResultView: View {
    @EnvironmentObject private var model: AppModel
    let action: MoleAction
    let result: CommandResult
    let runError: String?
    @State private var showRaw = true
    @State private var showRerunConfirmation = false

    private var cleanOutput: String { MDText.normalizedOutput(result) }
    private var hadIssue: Bool { result.exitCode != 0 || result.timedOut }
    private var tint: Color { hadIssue ? .mdAmber : .mdAccent }

    private var title: String {
        if result.timedOut { return "任务超时，已停止" }
        if result.exitCode == 0 {
            return action == .clean ? "清理已完成" : "优化已完成"
        }
        return "Mole 已结束，请检查结果"
    }

    private var subtitle: String {
        if result.timedOut {
            return "Mole 运行时间超过上限，任务已停止。请查看下方输出，确认已经完成了哪些部分。"
        }
        if result.exitCode == 0 {
            return action == .clean
                ? "Mole 已完成本次清理。实际清理结果以下方引擎输出为准。"
                : "Mole 已完成本次维护；不可用、被跳过或未获授权的任务以下方输出为准。"
        }
        return "Mole 返回了状态 \(result.exitCode)。这不一定是完全失败：某些维护项不可用或被跳过时也会如此。请查看下方输出。"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 14) {
                MDSymbolBadge(
                    systemName: hadIssue ? "exclamationmark.triangle.fill" : "checkmark.circle.fill",
                    tint: tint,
                    background: tint.opacity(0.12),
                    size: 48,
                    iconSize: 20
                )
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        MDStatusPill(
                            text: "已执行",
                            tint: tint,
                            background: tint.opacity(0.11),
                            systemImage: "bolt.fill"
                        )
                        MDStatusPill(text: "用时 \(formatDuration(result.duration))", tint: .mdSecondary, background: .mdCanvas)
                    }
                    Text(title)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text(subtitle)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color.mdSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
            }

            if let runError, !runError.isEmpty {
                MDNoticeBanner(text: runError, title: "运行提示", style: .warning)
            }

            HStack(spacing: 9) {
                Button {
                    Task { await refresh() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("查看最新预览")
                    }
                }
                .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
                .disabled(model.state(for: action).isPreviewing)

                Button("在终端中打开交互版") {
                    Task { await model.continueInTerminal(action) }
                }
                .buttonStyle(MDSecondaryButtonStyle())
                Spacer()
                Button {
                    showRaw.toggle()
                } label: {
                    Label(showRaw ? "收起输出" : "展开输出", systemImage: showRaw ? "chevron.up" : "chevron.down")
                }
                .buttonStyle(MDQuietButtonStyle(tint: .mdSecondary))
            }

            if showRaw {
                MDTerminalOutput(text: cleanOutput, maxHeight: 440)
                HStack {
                    Text("命令：mole \(result.arguments.joined(separator: " "))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(Color.mdTertiary)
                    Spacer()
                    Button("复制输出") { MDClipboard.copy(cleanOutput) }
                        .buttonStyle(MDQuietButtonStyle())
                }
            }
        }
        .mdCard(padding: 20)
    }

    private func refresh() async {
        await model.preview(action)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        if duration >= 60 {
            return String(format: "%d 分 %02d 秒", Int(duration) / 60, Int(duration) % 60)
        }
        return String(format: "%.1f 秒", duration)
    }
}
