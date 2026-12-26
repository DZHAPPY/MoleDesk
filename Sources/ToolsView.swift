import SwiftUI
import AppKit

struct ToolsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showUninstaller = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                MDPageHeader(title: "更多工具", subtitle: "卸载应用与更多 Mole 能力") {
                    MDStatusPill(
                        text: "预览 · 明确确认 · 由 Mole 执行",
                        tint: .mdAccent,
                        background: .mdMint,
                        systemImage: "checkmark.shield.fill"
                    )
                }

                uninstallCard

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("更多清理工具")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.mdInk)
                        Text("先只读预览，再决定是否执行")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.mdSecondary)
                    }
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 230), spacing: 14)],
                        alignment: .leading,
                        spacing: 14
                    ) {
                        ForEach(MoleAction.toolActions) { action in
                            ToolPreviewCard(action: action)
                        }
                    }
                }

                utilitiesCard

                HStack(spacing: 7) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 10.5, weight: .medium))
                    Text("应用内卸载只会在你点击原生确认框后，才向 Mole 发送确认；需要管理员授权或 Homebrew 管理的应用仍可在终端中继续。MoleDesk 不会读取或保存你的密码。")
                        .font(.system(size: 10.5))
                    Spacer(minLength: 0)
                }
                .foregroundStyle(Color.mdTertiary)
                .padding(.horizontal, 2)
            }
            .padding(.top, 28)
            .padding(.horizontal, MDMetrics.pagePadding)
            .padding(.bottom, 30)
            .frame(maxWidth: MDMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color.mdCanvas)
        .sheet(isPresented: $showUninstaller, onDismiss: {
            model.clearFinishedUninstallExecution()
        }) {
            UninstallerSheet()
                .environmentObject(model)
        }
        .sheet(item: $model.activeToolSheet) { action in
            ToolPreviewSheet(action: action)
                .environmentObject(model)
        }
    }

    private var uninstallCard: some View {
        HStack(spacing: 16) {
            MDSymbolBadge(systemName: "trash.fill", tint: .mdRed, background: .mdRedBg, size: 54, iconSize: 22)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Text("卸载应用")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    MDStatusPill(text: "安全预览", tint: .mdAccent, background: .mdMint, systemImage: "eye.fill")
                }
                Text("选择应用，先查看 Mole 的只读预览，然后可在应用内确认卸载。需要管理员授权或 Homebrew 管理的应用会在说明中提示你改用终端继续。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mdSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button {
                showUninstaller = true
            } label: {
                Label("选择应用…", systemImage: "chevron.right")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
        }
        .mdCard(padding: 20)
    }

    private var utilitiesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MDCardTitle(
                title: "保护与高级设置",
                subtitle: "这些功能需要逐项交互，点击后会在系统终端中打开对应的 Mole 界面"
            )
            VStack(spacing: 0) {
                UtilityRow(
                    icon: "hand.raised.fill",
                    tint: .mdAccent,
                    background: .mdMint,
                    title: "清理保护名单",
                    detail: "指定不希望被 mo clean 清理的缓存、路径或废纸篓"
                ) {
                    Task { await model.openWhitelist(for: .clean) }
                }
                MDHairline().padding(.leading, 48)
                UtilityRow(
                    icon: "wrench.adjustable.fill",
                    tint: .mdAmber,
                    background: .mdAmberBg,
                    title: "优化保护名单",
                    detail: "排除不想让 mo optimize 处理的维护任务或路径"
                ) {
                    Task { await model.openWhitelist(for: .optimize) }
                }
                MDHairline().padding(.leading, 48)
                UtilityRow(
                    icon: "touchid",
                    tint: .mdBlue,
                    background: .mdBlueBg,
                    title: "Touch ID for sudo",
                    detail: "用触控 ID 授权需要管理员权限的命令"
                ) {
                    Task { await model.openTouchID() }
                }
                MDHairline().padding(.leading, 48)
                UtilityRow(
                    icon: "arrow.triangle.2.circlepath",
                    tint: .mdAccent,
                    background: .mdMint,
                    title: "更新 Mole",
                    detail: "在终端中运行 mo update 或 Homebrew 更新流程"
                ) {
                    Task { await model.openUpdate() }
                }
                MDHairline().padding(.leading, 48)
                UtilityRow(
                    icon: "terminal.fill",
                    tint: .mdSecondary,
                    background: .mdCanvas,
                    title: "完整 Mole 主菜单",
                    detail: "打开 Mole 的原始终端菜单，访问全部官方功能"
                ) {
                    Task { await model.openMoleMenu() }
                }
            }
        }
        .mdCard(padding: 18)
    }
}

// MARK: - Tool cards

private struct ToolPreviewCard: View {
    @EnvironmentObject private var model: AppModel
    let action: MoleAction
    @State private var hovering = false

    private var tint: Color {
        switch action {
        case .installer: return .mdBlue
        case .purge: return Color(hex: "#8058A8")
        case .slim: return .mdAccent
        default: return .mdAccent
        }
    }

    private var background: Color {
        switch action {
        case .installer: return .mdBlueBg
        case .purge: return Color(hex: "#F1EAF8")
        case .slim: return .mdMint
        default: return .mdMint
        }
    }

    var body: some View {
        let state = model.state(for: action)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                MDSymbolBadge(systemName: action.icon, tint: tint, background: background, size: 40, iconSize: 16)
                Spacer()
                if state.isPreviewing {
                    MDStatusPill(text: "扫描中…", tint: tint, background: background)
                } else {
                    MDStatusPill(text: "先预览", tint: tint, background: background, systemImage: "eye.fill")
                }
            }
            Text(action.title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Color.mdInk)
                .padding(.top, 12)
            Text(action.subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(Color.mdSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            Spacer(minLength: 15)
            HStack(spacing: 7) {
                Button {
                    model.activeToolSheet = action
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text("只读预览")
                    }
                }
                .buttonStyle(MDPrimaryButtonStyle(tint: tint))
                Button {
                    Task { await model.continueInTerminal(action) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "terminal.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text("终端继续")
                    }
                }
                .buttonStyle(MDSecondaryButtonStyle())
            }
        }
        .padding(17)
        .frame(maxWidth: .infinity, minHeight: 204, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(hovering ? tint.opacity(0.25) : Color.black.opacity(0.045), lineWidth: 1)
        )
        .shadow(color: Color(hex: "#183A2C").opacity(0.045), radius: 14, x: 0, y: 5)
        .onHover { hovering = $0 }
        .animation(.easeInOut(duration: 0.15), value: hovering)
    }
}

private struct UtilityRow: View {
    let icon: String
    let tint: Color
    let background: Color
    let title: String
    let detail: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                MDSymbolBadge(systemName: icon, tint: tint, background: background, size: 34, iconSize: 13)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text(detail)
                        .font(.system(size: 10.8))
                        .foregroundStyle(Color.mdSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                HStack(spacing: 4) {
                    Text("在终端中打开")
                        .font(.system(size: 10.5, weight: .medium))
                    Image(systemName: "arrow.up.forward")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(hovering ? tint : Color.mdTertiary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 9)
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

// MARK: - Preview sheet

struct ToolPreviewSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let action: MoleAction
    let autoRun: Bool
    @State private var showRaw = false

    init(action: MoleAction, autoRun: Bool = true) {
        self.action = action
        self.autoRun = autoRun
    }

    private var tint: Color {
        switch action {
        case .installer: return .mdBlue
        case .purge: return Color(hex: "#8058A8")
        case .slim: return .mdAccent
        default: return .mdAccent
        }
    }

    private var tintBg: Color {
        switch action {
        case .installer: return .mdBlueBg
        case .purge: return Color(hex: "#F1EAF8")
        case .slim: return .mdMint
        default: return .mdMint
        }
    }

    private var interactionHint: String {
        switch action {
        case .installer:
            return "终端中，你可以逐项选择要移除的安装包；只有按 Mole 的提示再次确认后才会删除。"
        case .purge:
            return "终端中，你可以查看项目产物并按 Mole 的建议选择；只有再次确认后才会删除可重建的产物。"
        case .slim:
            return "终端中，你选择应用并确认后，Mole 才在副本上移除 Intel 代码；副本验证通过后才替换原应用，原应用会移入废纸篓。"
        default:
            return "实际任务会在终端中由 Mole 再次确认后执行。"
        }
    }

    var body: some View {
        let state = model.state(for: action)
        VStack(spacing: 0) {
            sheetHeader
            Rectangle().fill(Color.mdLine).frame(height: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let result = state.preview {
                        previewContent(result: result, state: state)
                    } else if let error = state.previewError {
                        MDNoticeBanner(
                            text: error,
                            title: "预览没有完成",
                            style: .error,
                            actionTitle: "重试",
                            action: { Task { await model.previewTool(action) } }
                        )
                        .mdCard(padding: 14)
                    } else {
                        MDLoadingBlock(
                            title: "正在运行只读预览…",
                            detail: "Mole 只检查信息，不会删除文件或修改设置。"
                        )
                        .mdCard()
                    }
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Rectangle().fill(Color.mdLine).frame(height: 1)
            sheetFooter(state: state)
        }
        .frame(width: 840, height: 660)
        .background(Color.mdCanvas)
        .task(id: action) {
            if autoRun { await model.previewTool(action) }
        }
    }

    private var sheetHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            MDSymbolBadge(systemName: action.icon, tint: tint, background: tintBg, size: 42, iconSize: 17)
            VStack(alignment: .leading, spacing: 2) {
                Text(action.title)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(action.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.mdSecondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 12)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(Color.mdSecondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.mdCanvas))
            }
            .buttonStyle(.plain)
            .help("关闭预览")
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.7))
    }

    @ViewBuilder
    private func previewContent(result: CommandResult, state: OperationState) -> some View {
        let doc = PreviewParser.parse(result, action: action)

        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .top, spacing: 13) {
                MDSymbolBadge(systemName: action.icon, tint: tint, background: tintBg, size: 46, iconSize: 19)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        MDStatusPill(
                            text: "只读预览 · 未改动文件",
                            tint: .mdAccent,
                            background: .mdMint,
                            systemImage: "checkmark.shield.fill"
                        )
                        if state.isPreviewing {
                            MDStatusPill(text: "正在刷新…", tint: .mdBlue, background: .mdBlueBg, systemImage: "arrow.clockwise")
                        }
                    }
                    Text(doc.headline)
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    if let detail = doc.detailLine {
                        Text(detail)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.mdSecondary)
                    }
                }
                Spacer(minLength: 8)
                if let date = model.state(for: action).previewAt {
                    Text(MDFormat.clock(date))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.mdTertiary)
                        .padding(.top, 4)
                }
            }

            MDNoticeBanner(text: interactionHint, title: "接下来会发生什么", style: .info)

            if let error = state.previewError, !error.isEmpty {
                MDNoticeBanner(text: error, title: "预览提示", style: .warning)
            }
            if result.exitCode != 0 && !result.timedOut {
                MDNoticeBanner(
                    text: "Mole 的预览进程返回了状态 \(result.exitCode)，但下方保留了它已返回的内容。请查看是否有项目被跳过或无法读取。",
                    title: "预览中有需要留意的项目",
                    style: .warning
                )
            }
            ForEach(doc.notes, id: \.self) { note in
                MDNoticeBanner(text: note, style: .warning)
            }

            if doc.sections.isEmpty {
                MDTerminalOutput(text: doc.displayText, maxHeight: 360)
                HStack {
                    Text("中文摘要 · 由本机词条翻译，文件名/路径保持不变")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.mdSecondary)
                    Spacer()
                    Button(showRaw ? "收起英文原文" : "查看英文原文") {
                        withAnimation(.easeInOut(duration: 0.16)) { showRaw.toggle() }
                    }
                    .buttonStyle(MDQuietButtonStyle(tint: .mdSecondary))
                    Button("复制中文摘要") { MDClipboard.copy(doc.displayText) }
                        .buttonStyle(MDQuietButtonStyle())
                }
                if showRaw {
                    MDTerminalOutput(text: doc.rawText, maxHeight: 240)
                }
            } else {
                ForEach(doc.sections) { section in
                    PreviewSectionCard(section: section)
                }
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
                    MDTerminalOutput(text: doc.rawText, maxHeight: 320)
                }
            }
        }
    }

    private func sheetFooter(state: OperationState) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("预览是只读的；实际任务由 Mole 在终端中再次确认。")
                    .font(.system(size: 10.5))
            }
            .foregroundStyle(Color.mdTertiary)
            Spacer(minLength: 8)
            Button {
                Task { await model.previewTool(action) }
            } label: {
                HStack(spacing: 6) {
                    if state.isPreviewing {
                        ProgressView().controlSize(.small).scaleEffect(0.7)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    Text(state.preview == nil ? "重试预览" : "重新扫描")
                }
            }
            .buttonStyle(MDSecondaryButtonStyle())
            .disabled(state.isPreviewing)

            Button {
                Task { await model.continueInTerminal(action) }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text("在终端中继续…")
                }
            }
            .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
            .disabled(state.isPreviewing)
            .help("打开系统终端，进入 Mole 的交互式选择与确认界面")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 13)
        .background(Color.white.opacity(0.72))
    }
}

// MARK: - Uninstaller sheet

struct UninstallerSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let autoLoad: Bool
    @State private var searchText = ""
    @State private var hoveredID: String?
    @State private var showUninstallConfirmation = false
    @State private var showRawUninstall = false
    @FocusState private var searchFocused: Bool

    init(autoLoad: Bool = true) {
        self.autoLoad = autoLoad
    }

    private var state: UninstallState { model.uninstallState }

    private func closeSheet() {
        guard model.uninstallExecution?.isRunning != true else { return }
        dismiss()
    }

    private var filteredApps: [InstalledApp] {
        let all = state.apps.sorted {
            $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return all }
        return all.filter { app in
            app.displayName.localizedCaseInsensitiveContains(query)
                || (app.bundleID ?? "").localizedCaseInsensitiveContains(query)
                || (app.path ?? "").localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader
            Rectangle().fill(Color.mdLine).frame(height: 1)
            if let execution = model.uninstallExecution {
                UninstallExecutionPane(execution: execution)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .environmentObject(model)
            } else {
                HStack(spacing: 0) {
                    appList
                        .frame(width: 326)
                        .background(Color.white)
                    Rectangle().fill(Color.mdLine).frame(width: 1)
                    detailPane
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.mdCanvas)
                }
            }
        }
        .frame(width: 960, height: 660)
        .background(Color.white)
        .task {
            if autoLoad, model.uninstallExecution == nil { await model.loadInstalledApps() }
        }
        .interactiveDismissDisabled(model.uninstallExecution?.isRunning == true)
        .alert("在应用内卸载 \(state.selectedApp?.displayName ?? "这个应用")？", isPresented: $showUninstallConfirmation) {
            Button("取消", role: .cancel) {}
            Button("确认卸载", role: .destructive) {
                Task { await model.startInAppUninstall() }
            }
        } message: {
            Text("Mole 将按上方预览执行卸载：应用默认会移到废纸篓（可在废纸篓恢复），并移除预览列出的关联文件；--keep-data 会保留个人数据。只有点击“确认卸载”后，MoleDesk 才会向 Mole 发送确认信号，随后在本窗口显示中文结果。Mole 可能再次校验应用状态；若中途出现管理员授权提示，本应用会安全停止，不会移除文件。")
        }
    }

    private var sheetHeader: some View {
        HStack(spacing: 12) {
            MDSymbolBadge(systemName: "trash.fill", tint: .mdRed, background: .mdRedBg, size: 42, iconSize: 17)
            VStack(alignment: .leading, spacing: 2) {
                Text("卸载应用")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text("选择应用 → 只读预览 → 在应用内确认卸载")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.mdSecondary)
            }
            Spacer()
            Button {
                closeSheet()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(Color.mdSecondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.mdCanvas))
            }
            .buttonStyle(.plain)
            .disabled(model.uninstallExecution?.isRunning == true)
            .opacity(model.uninstallExecution?.isRunning == true ? 0.35 : 1)
            .help(model.uninstallExecution?.isRunning == true ? "卸载进行中，请等待结果" : "关闭")
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 15)
    }

    private var appList: some View {
        VStack(spacing: 0) {
            VStack(spacing: 9) {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.mdSecondary)
                    TextField("搜索应用名称、Bundle ID 或路径", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .focused($searchFocused)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            searchFocused = true
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.mdTertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 35)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.mdCanvas))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.mdLine, lineWidth: 1))

                HStack {
                    Text("\(filteredApps.count) 个应用")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.mdSecondary)
                    Spacer()
                    Button {
                        Task { await model.loadInstalledApps(force: true) }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text("重新扫描")
                        }
                        .font(.system(size: 10.5, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.mdAccent)
                    .disabled(state.appsLoading)
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 14)
            .padding(.bottom, 8)

            if state.appsLoading && state.apps.isEmpty {
                MDLoadingBlock(title: "正在读取已安装应用…", detail: "Mole 正在列出可以处理的应用。")
            } else if let error = state.appsError, state.apps.isEmpty {
                VStack(spacing: 10) {
                    MDNoticeBanner(text: error, title: "读取应用列表失败", style: .error)
                    Button("重新读取") {
                        Task { await model.loadInstalledApps(force: true) }
                    }
                    .buttonStyle(MDSecondaryButtonStyle())
                }
                .padding(15)
            } else if filteredApps.isEmpty {
                MDEmptyHint(
                    systemName: "magnifyingglass",
                    title: "没有匹配的应用",
                    message: searchText.isEmpty ? "Mole 没有返回可卸载的应用。" : "换一个名称或 Bundle ID 再试试。"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(filteredApps) { app in
                            UninstallAppRow(
                                app: app,
                                selected: state.selectedID == app.id,
                                hovered: hoveredID == app.id
                            ) {
                                model.selectAppForUninstall(app)
                            }
                            .onHover { hovering in
                                hoveredID = hovering ? app.id : (hoveredID == app.id ? nil : hoveredID)
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 12)
                }
            }
        }
    }

    @ViewBuilder
    private var detailPane: some View {
        if let app = state.selectedApp {
            appDetail(app)
        } else {
            VStack {
                Spacer()
                MDEmptyHint(
                    systemName: "cursorarrow.click.2",
                    title: "从左侧选择一个应用",
                    message: "选中后先生成只读预览，确认清单无误后即可在应用内确认卸载。"
                )
                Spacer()
            }
            .padding(30)
        }
    }

    private func appDetail(_ app: InstalledApp) -> some View {
        let eligibility = model.inAppUninstallEligibility(for: app)
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    appIdentity(app)
                    HStack(spacing: 7) {
                        MDStatusPill(text: app.sourceTitle, tint: .mdBlue, background: .mdBlueBg, systemImage: "shippingbox.fill")
                        if let size = app.size, !size.isEmpty {
                            MDStatusPill(text: size, tint: .mdSecondary, background: Color.white)
                        }
                        MDStatusPill(text: "先预览", tint: .mdAccent, background: .mdMint, systemImage: "eye.fill")
                    }
                    MDNoticeBanner(
                        text: "只读预览不会卸载任何东西。确认后，Mole 会在应用内执行卸载：应用默认先移到废纸篓（可在废纸篓恢复），并移除预览列出的关联文件。预览使用 --keep-data，个人数据不会被主动清理。Homebrew 管理或需要管理员权限的应用仍需在终端中继续。",
                        title: "卸载前请确认",
                        style: .info
                    )
                    HStack(spacing: 8) {
                        Button {
                            Task { await model.previewUninstall() }
                        } label: {
                            HStack(spacing: 6) {
                                if state.isPreviewing {
                                    ProgressView().controlSize(.small).scaleEffect(0.7)
                                } else {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 11.5, weight: .semibold))
                                }
                                Text(state.isPreviewing ? "正在预览…" : "预览卸载")
                            }
                        }
                        .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
                        .disabled(state.isPreviewing)

                        Button {
                            showUninstallConfirmation = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("直接卸载…")
                            }
                        }
                        .buttonStyle(MDDestructiveButtonStyle())
                        .disabled(state.isPreviewing || !eligibility.allowed)
                        .help(eligibility.allowed ? "在应用内确认后，由 Mole 将应用移到废纸篓" : (eligibility.reason ?? "请先生成这个应用的只读预览"))

                        Button {
                            Task { await model.continueUninstallInTerminal() }
                        } label: {
                            Label("终端继续…", systemImage: "terminal.fill")
                        }
                        .buttonStyle(MDSecondaryButtonStyle())
                        .disabled(state.isPreviewing)
                        Spacer()
                    }

                    if state.preview != nil, !state.isPreviewing, !eligibility.allowed {
                        MDNoticeBanner(
                            text: (eligibility.reason ?? "Mole 没有给出可执行的卸载计划。") + " 你仍然可以使用“终端继续…”完成这类应用。",
                            title: "应用内直接卸载暂不可用",
                            style: .warning
                        )
                    }

                    if state.isPreviewing && state.preview == nil {
                        MDLoadingBlock(title: "Mole 正在检查卸载预览…", detail: "只读取应用与关联路径，不会移动或删除文件。")
                    } else if let error = state.previewError, state.preview == nil {
                        MDNoticeBanner(
                            text: error,
                            title: "预览没有完成",
                            style: .error,
                            actionTitle: "重试",
                            action: { Task { await model.previewUninstall() } }
                        )
                    } else if let preview = state.preview {
                        uninstallPreview(preview, app: app)
                            .id("preview-area")
                    } else {
                        HStack(spacing: 9) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.mdSecondary)
                            Text("点击“预览卸载”查看 Mole 计划处理的项目。")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Color.mdSecondary)
                        }
                        .padding(.top, 2)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 10, weight: .medium))
                        Text("卸载由 Mole 执行并校验；MoleDesk 不会读取或保存你的密码。")
                            .font(.system(size: 10.5))
                    }
                    .foregroundStyle(Color.mdTertiary)
                    .padding(.top, 2)
                }
                .padding(22)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: state.preview?.id) { _ in
                guard state.preview != nil else { return }
                showRawUninstall = false
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo("preview-area", anchor: .bottom)
                }
            }
        }
    }

    private func appIdentity(_ app: InstalledApp) -> some View {
        HStack(alignment: .top, spacing: 13) {
            AppIconView(path: app.path, size: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.displayName)
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                    .lineLimit(2)
                if let path = app.path {
                    Text(MDFormat.abridgedPath(path))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(Color.mdSecondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let bundleID = app.bundleID, !bundleID.isEmpty {
                    Text(bundleID)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.mdTertiary)
                        .lineLimit(1)
                        .textSelection(.enabled)
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func uninstallPreview(_ preview: CommandResult, app: InstalledApp) -> some View {
        let rawText = MDText.normalizedOutput(preview)
        let text = MoleLocalizer.uninstallText(rawText)
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                MDStatusPill(
                    text: "只读预览 · 未改动文件",
                    tint: .mdAccent,
                    background: .mdMint,
                    systemImage: "checkmark.shield.fill"
                )
                Spacer()
                if let date = state.previewAt {
                    Text("生成于 \(MDFormat.clock(date))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.mdTertiary)
                }
            }
            if preview.exitCode != 0 && !preview.timedOut {
                MDNoticeBanner(
                    text: "Mole 的预览进程返回了状态 \(preview.exitCode)。请仔细查看下方输出；有些应用可能无法由 Mole 安全卸载。",
                    title: "请先阅读 Mole 的提示",
                    style: .warning
                )
            }
            MDTerminalOutput(text: text, maxHeight: 270)
            HStack {
                Text("中文翻译 · \(app.displayName)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.mdSecondary)
                Spacer()
                Button(showRawUninstall ? "收起英文原文" : "查看英文原文") {
                    withAnimation(.easeInOut(duration: 0.16)) { showRawUninstall.toggle() }
                }
                .buttonStyle(MDQuietButtonStyle(tint: .mdSecondary))
                Button("复制中文") { MDClipboard.copy(text) }
                    .buttonStyle(MDQuietButtonStyle())
            }
            if showRawUninstall {
                MDTerminalOutput(text: rawText, maxHeight: 190)
            }
        }
    }
}

private struct UninstallAppRow: View {
    let app: InstalledApp
    let selected: Bool
    let hovered: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                AppIconView(path: app.path, size: 31)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.displayName)
                        .font(.system(size: 12.3, weight: selected ? .semibold : .medium, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .lineLimit(1)
                    Text("\(app.sourceTitle) · \(app.size ?? "—")")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.mdSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.mdAccent)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(selected ? Color.mdMint : (hovered ? Color.mdCanvas : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(selected ? Color.mdAccent.opacity(0.22) : Color.clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct AppIconView: View {
    let path: String?
    var size: CGFloat = 32

    var body: some View {
        Group {
            if let path, FileManager.default.fileExists(atPath: path) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
            } else {
                MDSymbolBadge(systemName: "square.grid.2x2.fill", tint: .mdSecondary, background: .mdCanvas, size: size, iconSize: size * 0.36)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
    }
}
