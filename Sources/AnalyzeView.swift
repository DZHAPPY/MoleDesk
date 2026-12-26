import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct AnalyzeView: View {
    @EnvironmentObject private var model: AppModel
    @State private var pathDraft = ""
    @State private var showImporter = false
    @FocusState private var pathFocused: Bool

    private var state: AnalyzeState { model.analyzeState }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                header
                pathBar
                presets
                resultArea
                footer
            }
            .padding(.top, 28)
            .padding(.horizontal, MDMetrics.pagePadding)
            .padding(.bottom, 30)
            .frame(maxWidth: MDMetrics.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color.mdCanvas)
        .onAppear {
            if pathDraft.isEmpty { pathDraft = state.path }
        }
        .onChange(of: state.path) { newValue in
            pathDraft = newValue
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url):
                pathDraft = url.path
                Task { await model.scanAnalyze(path: url.path) }
            case .failure(let error):
                model.analyzeState.error = "无法选择文件夹：\(error.localizedDescription)"
            }
        }
    }

    private var header: some View {
        MDPageHeader(title: "空间分析", subtitle: "用 Mole 找出占用空间的目录") {
            HStack(spacing: 10) {
                if let lastScan = state.lastScan {
                    Text("扫描于 \(MDFormat.clock(lastScan))")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                Button {
                    Task { await model.openAnalyzerInTerminal() }
                } label: {
                    Label("交互式终端", systemImage: "terminal.fill")
                }
                .buttonStyle(MDSecondaryButtonStyle())
                .help("在终端中打开 Mole 的交互式磁盘浏览器")
            }
        }
    }

    private var pathBar: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Image(systemName: "folder.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.mdAccent)
                TextField("输入或粘贴要分析的文件夹路径", text: $pathDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundStyle(Color.mdInk)
                    .focused($pathFocused)
                    .onSubmit { submit() }
                if !pathDraft.isEmpty {
                    Button {
                        pathDraft = ""
                        pathFocused = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.mdTertiary)
                    }
                    .buttonStyle(.plain)
                    .help("清空路径")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.mdCanvas.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(pathFocused ? Color.mdAccent.opacity(0.5) : Color.mdLine, lineWidth: 1)
            )

            HStack(spacing: 8) {
                Button {
                    showImporter = true
                } label: {
                    Label("选择文件夹…", systemImage: "folder.badge.plus")
                }
                .buttonStyle(MDSecondaryButtonStyle())

                Spacer()

                Button {
                    submit()
                } label: {
                    HStack(spacing: 6) {
                        if state.isLoading {
                            ProgressView().controlSize(.small).scaleEffect(0.7)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        Text(state.isLoading ? "正在扫描…" : "开始扫描")
                    }
                }
                .buttonStyle(MDPrimaryButtonStyle())
                .disabled(state.isLoading)
            }
        }
        .mdCard(padding: 15, radius: 17)
    }

    private var presets: some View {
        HStack(spacing: 7) {
            Text("常用位置")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.mdSecondary)
                .padding(.trailing, 3)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(locationPresets, id: \.path) { preset in
                        Button {
                            pathDraft = preset.path
                            Task { await model.scanAnalyze(path: preset.path) }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: preset.icon)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(preset.title)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                            }
                            .foregroundStyle(state.path == preset.path ? Color.white : Color.mdInk.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(state.path == preset.path ? Color.mdAccent : Color.white)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(state.path == preset.path ? Color.clear : Color.mdLine, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(state.isLoading)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var resultArea: some View {
        if state.isLoading {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 13) {
                    ZStack {
                        Circle().fill(Color.mdBlueBg).frame(width: 52, height: 52)
                        ProgressView().controlSize(.small)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Mole 正在分析这个文件夹…")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.mdInk)
                        Text(MDFormat.abridgedPath(state.path))
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(Color.mdSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                Text("较大的目录可能需要一些时间。Mole 只读取目录信息，不会删除或移动任何文件。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mdSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .mdCard(padding: 20)
        } else if let error = state.error {
            VStack(alignment: .leading, spacing: 13) {
                MDNoticeBanner(text: error, title: "扫描没有完成", style: .error)
                HStack(spacing: 9) {
                    Button("重试当前路径") {
                        Task { await model.scanAnalyze(path: pathDraft) }
                    }
                    .buttonStyle(MDSecondaryButtonStyle())
                    Button("回到主目录") {
                        let home = NSHomeDirectory()
                        pathDraft = home
                        Task { await model.scanAnalyze(path: home) }
                    }
                    .buttonStyle(MDQuietButtonStyle())
                }
            }
            .mdCard(padding: 17)
        } else if let report = state.report {
            AnalyzeReportContent(report: report, shownPath: state.path, notice: state.notice)
                .id(report.path ?? state.path)
        } else {
            VStack(spacing: 0) {
                MDEmptyHint(
                    systemName: "chart.pie.fill",
                    title: "选择一个位置开始分析",
                    message: "输入路径、选择文件夹，或点击上方的常用位置。Mole 会列出占用最大的项目；点击文件夹可以继续深入。"
                )
            }
            .mdCard(padding: 10)
        }
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10.5, weight: .medium))
            Text("空间分析是只读的；删除文件仍需前往 Mole 的交互式终端并由你亲自确认。")
                .font(.system(size: 10.5))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.mdTertiary)
        .padding(.horizontal, 2)
    }

    private struct LocationPreset {
        let title: String
        let icon: String
        let path: String
    }

    private var locationPresets: [LocationPreset] {
        let home = NSHomeDirectory()
        return [
            LocationPreset(title: "主目录", icon: "house.fill", path: home),
            LocationPreset(title: "应用程序", icon: "app.badge.fill", path: "/Applications"),
            LocationPreset(title: "下载", icon: "arrow.down.circle.fill", path: "\(home)/Downloads"),
            LocationPreset(title: "桌面", icon: "menubar.dock.rectangle", path: "\(home)/Desktop"),
            LocationPreset(title: "文稿", icon: "doc.fill", path: "\(home)/Documents"),
            LocationPreset(title: "外接卷宗", icon: "externaldrive.fill", path: "/Volumes")
        ]
    }

    private func submit() {
        let trimmed = pathDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            model.analyzeState.error = "请先输入或选择一个文件夹路径。"
            return
        }
        pathFocused = false
        Task { await model.scanAnalyze(path: trimmed) }
    }
}

// MARK: - Report

private struct AnalyzeReportContent: View {
    @EnvironmentObject private var model: AppModel
    let report: AnalyzeReport
    let shownPath: String
    let notice: String?
    @State private var showAllEntries = false
    @State private var hoveredID: String?

    private var entries: [AnalyzeEntry] { report.sortedEntries }
    private var visibleEntries: [AnalyzeEntry] {
        showAllEntries ? entries : Array(entries.prefix(12))
    }
    private var maxSize: Int64 { max(entries.first?.size ?? 0, 1) }
    private var displayPath: String { report.path ?? shownPath }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            summaryCard

            if (report.scanStatus ?? "").lowercased() != "complete" {
                MDNoticeBanner(
                    text: partialMessage,
                    title: report.scanTitle,
                    style: report.scanStatus == "unavailable" ? .error : .warning
                )
            } else if let notice, !notice.isEmpty {
                MDNoticeBanner(text: notice, title: "扫描提示", style: .warning)
            }

            entriesCard

            if let largeFiles = report.largeFiles, !largeFiles.isEmpty {
                largeFilesCard(largeFiles)
            }
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .center, spacing: 13) {
                MDSymbolBadge(systemName: "folder.fill", tint: .mdBlue, background: .mdBlueBg, size: 48, iconSize: 20)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(report.overview == true ? "磁盘概览" : "分析结果")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.mdSecondary)
                        MDStatusPill(
                            text: report.scanTitle,
                            tint: report.scanStatus == "complete" ? .mdAccent : .mdAmber,
                            background: report.scanStatus == "complete" ? .mdMint : .mdAmberBg,
                            systemImage: report.scanStatus == "complete" ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                        )
                    }
                    Text(locationTitle(displayPath))
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .lineLimit(1)
                    Text(MDFormat.abridgedPath(displayPath))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Color.mdSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 8)
                Button {
                    Task { await model.analyzeParentDirectory() }
                } label: {
                    Label("上一级", systemImage: "arrow.up")
                }
                .buttonStyle(MDSecondaryButtonStyle())
                .disabled(displayPath == "/")
            }
            MDHairline()
            HStack(spacing: 12) {
                ReportStat(label: "占用空间", value: MDFormat.bytes(report.totalSize), icon: "internaldrive")
                ReportStat(label: "文件数量", value: MDFormat.integer(report.totalFiles), icon: "doc.on.doc")
                ReportStat(label: "扫描耗时", value: durationText, icon: "stopwatch")
            }
        }
        .mdCard(padding: 19)
    }

    private var durationText: String {
        guard let ms = report.durationMS else { return "—" }
        if ms >= 1000 { return String(format: "%.1f 秒", Double(ms) / 1000) }
        return "\(ms) 毫秒"
    }

    private var partialMessage: String {
        if report.scanStatus == "unavailable" {
            return "Mole 无法读取这个位置，或目录已经不存在。可返回上一级，或在终端中打开交互式分析。"
        }
        return "部分子目录因为系统权限或临时错误未能读取，合计数字只包含 Mole 能读取的部分。"
    }

    private var entriesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 9) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("占用最大的项目")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text("按大小排序 · 点击文件夹继续分析，点击文件在 Finder 中显示")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                Spacer()
                if entries.count > 12 {
                    Button(showAllEntries ? "收起" : "全部 \(entries.count) 项") {
                        showAllEntries.toggle()
                    }
                    .buttonStyle(MDQuietButtonStyle())
                }
            }
            .padding(.bottom, 10)

            if entries.isEmpty {
                MDEmptyHint(
                    systemName: "folder",
                    title: "这里没有可显示的条目",
                    message: "这个文件夹可能是空的，或者 Mole 无法读取它的内容。"
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(visibleEntries.enumerated()), id: \.element.id) { index, entry in
                        AnalyzeEntryRow(
                            entry: entry,
                            maxSize: maxSize,
                            isHovered: hoveredID == entry.id,
                            action: { open(entry) }
                        )
                        .onHover { hovering in
                            hoveredID = hovering ? entry.id : (hoveredID == entry.id ? nil : hoveredID)
                        }
                        if index < visibleEntries.count - 1 {
                            MDHairline().padding(.leading, 46)
                        }
                    }
                }
            }
        }
        .mdCard(padding: 17)
    }

    private func largeFilesCard(_ files: [AnalyzeEntry]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mole 发现的大文件")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                    Text("只用于帮你了解空间占用，点击可在 Finder 中显示")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mdSecondary)
                }
                Spacer()
            }
            VStack(spacing: 0) {
                ForEach(Array(files.prefix(12).enumerated()), id: \.offset) { index, file in
                    Button {
                        reveal(file.path)
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "doc.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.mdAmber)
                                .frame(width: 28, height: 28)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.mdAmberBg))
                            Text(file.displayName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.mdInk)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(MDFormat.bytes(file.size))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.mdInk)
                            Image(systemName: "arrow.up.forward.square")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.mdTertiary)
                        }
                        .padding(.vertical, 7)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if index < min(files.count, 12) - 1 { MDHairline().padding(.leading, 37) }
                }
            }
        }
        .mdCard(padding: 17)
    }

    private func open(_ entry: AnalyzeEntry) {
        if entry.isDir == true, let path = entry.path {
            Task { await model.scanAnalyze(path: path) }
        } else {
            reveal(entry.path)
        }
    }

    private func reveal(_ path: String?) {
        guard let path else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    private func locationTitle(_ path: String) -> String {
        if path == NSHomeDirectory() { return "主目录" }
        if path == "/" { return "Macintosh HD" }
        let last = URL(fileURLWithPath: path).lastPathComponent
        return last.isEmpty ? path : last
    }
}

private struct ReportStat: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Color.mdSecondary)
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.mdCanvas))
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.mdSecondary)
                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AnalyzeEntryRow: View {
    let entry: AnalyzeEntry
    let maxSize: Int64
    let isHovered: Bool
    let action: () -> Void

    private var isDirectory: Bool { entry.isDir == true }
    private var fraction: Double {
        guard let size = entry.size, maxSize > 0 else { return 0 }
        return Double(size) / Double(maxSize)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                MDSymbolBadge(
                    systemName: isDirectory ? "folder.fill" : "doc.fill",
                    tint: isDirectory ? .mdBlue : .mdSecondary,
                    background: isDirectory ? .mdBlueBg : .mdCanvas,
                    size: 34,
                    iconSize: 13.5
                )
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(entry.displayName)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.mdInk)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if (entry.scanStatus ?? "").lowercased() == "partial" {
                            MDStatusPill(text: "部分可读", tint: .mdAmber, background: .mdAmberBg)
                        }
                        Spacer(minLength: 6)
                        Text(MDFormat.bytes(entry.size))
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.mdInk)
                            .fixedSize()
                    }
                    MDProgressBar(
                        value: fraction,
                        tint: isDirectory ? Color.mdBlue : Color.mdSecondary.opacity(0.55),
                        height: 4
                    )
                    Text(isDirectory ? "文件夹 · 点击继续分析" : "文件 · 点击在 Finder 中显示")
                        .font(.system(size: 9.5))
                        .foregroundStyle(Color.mdTertiary)
                }
                Image(systemName: isDirectory ? "chevron.right" : "arrow.up.forward.square")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(isHovered ? (isDirectory ? Color.mdBlue : Color.mdSecondary) : Color.mdTertiary.opacity(0.8))
                    .frame(width: 14)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isHovered ? Color.mdCanvas : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isDirectory ? "分析 \(entry.displayName)" : "在 Finder 中显示 \(entry.displayName)")
    }
}
