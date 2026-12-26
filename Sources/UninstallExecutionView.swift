import SwiftUI

struct UninstallExecutionPane: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let execution: UninstallExecutionState
    @State private var showEnglishRaw = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let outcome = execution.outcome {
                    outcomeCard(outcome)
                } else {
                    runningCard
                }
                if !execution.logText.isEmpty {
                    logCard
                }
                footer
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.mdCanvas)
    }

    // MARK: - Running

    private var runningCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 15) {
                ZStack {
                    Circle()
                        .fill(Color.mdBlueBg)
                        .frame(width: 56, height: 56)
                    ProgressView()
                        .controlSize(.small)
                }
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        MDStatusPill(text: "应用内卸载中", tint: .mdBlue, background: .mdBlueBg, systemImage: "bolt.fill")
                        MDStatusPill(text: "只读预览已确认", tint: .mdAccent, background: .mdMint, systemImage: "checkmark.circle.fill")
                    }
                    Text("正在卸载 \(execution.appName)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .lineLimit(2)
                    HStack(spacing: 7) {
                        ProgressView()
                            .controlSize(.mini)
                            .scaleEffect(0.7)
                        Text(execution.stage)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.mdAccent)
                    }
                    if let path = execution.appPath {
                        Text(MDFormat.abridgedPath(path))
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(Color.mdSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                progressStep(number: "1", title: "只读预览", detail: "已完成", done: true)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.mdTertiary)
                progressStep(number: "2", title: "应用内确认", detail: "已确认", done: true)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.mdTertiary)
                progressStep(number: "3", title: "Mole 执行", detail: "进行中", done: false)
            }

            MDNoticeBanner(
                text: "Mole 正在后台执行卸载并校验结果。请保持 MoleDesk 打开，直到本页显示结果；应用默认会先移到废纸篓（可在废纸篓恢复），并使用 --keep-data 保留个人数据。",
                title: "请稍候",
                style: .info
            )
        }
        .mdCard(padding: 20)
    }

    private func progressStep(number: String, title: String, detail: String, done: Bool) -> some View {
        HStack(spacing: 7) {
            ZStack {
                Circle()
                    .fill(done ? Color.mdMint : Color.mdBlueBg)
                    .frame(width: 23, height: 23)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(Color.mdAccent)
                } else {
                    Text(number)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdBlue)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(detail)
                    .font(.system(size: 9.5))
                    .foregroundStyle(done ? Color.mdAccent : Color.mdBlue)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(done ? Color.mdMintSoft : Color.mdCanvas)
        )
    }

    // MARK: - Result

    @ViewBuilder
    private func outcomeCard(_ outcome: UninstallRunOutcome) -> some View {
        let presentation = outcomePresentation(outcome)
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 14) {
                MDSymbolBadge(
                    systemName: presentation.icon,
                    tint: presentation.tint,
                    background: presentation.background,
                    size: 54,
                    iconSize: 22
                )
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        MDStatusPill(
                            text: presentation.badge,
                            tint: presentation.tint,
                            background: presentation.background,
                            systemImage: presentation.badgeIcon
                        )
                        if outcome.didConfirm {
                            MDStatusPill(text: "已在应用内确认", tint: .mdAccent, background: .mdMint, systemImage: "checkmark.circle.fill")
                        }
                        MDStatusPill(text: "用时 \(durationText(outcome.duration))", tint: .mdSecondary, background: .mdCanvas)
                    }
                    Text(presentation.title)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                        .lineLimit(2)
                    Text(presentation.message)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color.mdSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            if outcome.blockedByAdmin {
                MDNoticeBanner(
                    text: "Mole 在移除任何文件之前停下来了。需要管理员授权的应用暂不在应用内处理管理密码；请使用“在终端中继续…”，Mole 会重新显示完整预览，由你确认后继续。",
                    title: "已安全停止",
                    style: .warning
                )
            }

            HStack(spacing: 9) {
                if execution.succeeded {
                    Button("完成") {
                        model.clearFinishedUninstallExecution()
                        dismiss()
                    }
                    .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
                } else {
                    Button("返回应用列表") {
                        model.clearFinishedUninstallExecution()
                    }
                    .buttonStyle(MDPrimaryButtonStyle(tint: .mdAccent))
                    if model.uninstallState.selectedApp != nil {
                        Button {
                            Task { await model.continueUninstallInTerminal() }
                        } label: {
                            Label("在终端中继续…", systemImage: "terminal.fill")
                        }
                        .buttonStyle(MDSecondaryButtonStyle())
                    }
                }
                Spacer()
            }
        }
        .mdCard(padding: 20)
    }

    private func outcomePresentation(_ outcome: UninstallRunOutcome) -> OutcomePresentation {
        if outcome.blockedByAdmin {
            return OutcomePresentation(
                title: "需要管理员权限，已安全停止",
                message: "Mole 没有在此应用中移除任何文件。这个应用需要管理员授权；请使用“在终端中继续…”完成剩余步骤。",
                icon: "lock.shield.fill",
                badge: "未移除文件",
                badgeIcon: "exclamationmark.triangle.fill",
                tint: .mdAmber,
                background: .mdAmberBg
            )
        }
        if outcome.timedOut {
            return OutcomePresentation(
                title: "卸载超时，已停止",
                message: "Mole 没有在等待上限内完成。可能只处理了部分文件；请查看下方结果，必要时在终端中继续或核实应用是否仍在“应用程序”中。",
                icon: "clock.badge.exclamationmark.fill",
                badge: "已停止",
                badgeIcon: "exclamationmark.triangle.fill",
                tint: .mdAmber,
                background: .mdAmberBg
            )
        }
        if let launchError = outcome.launchError {
            return OutcomePresentation(
                title: "无法启动 Mole 卸载引擎",
                message: "系统没有成功启动卸载进程：\(launchError)",
                icon: "xmark.octagon.fill",
                badge: "未执行",
                badgeIcon: "xmark.circle.fill",
                tint: .mdRed,
                background: .mdRedBg
            )
        }
        if execution.succeeded {
            return OutcomePresentation(
                title: "\(execution.appName) 已卸载",
                message: "Mole 已完成应用内卸载。应用默认已移到废纸篓，可在废纸篓中恢复；本次使用 --keep-data，个人数据不会被主动清理。",
                icon: "checkmark.seal.fill",
                badge: "卸载完成",
                badgeIcon: "checkmark.circle.fill",
                tint: .mdAccent,
                background: .mdMint
            )
        }
        return OutcomePresentation(
            title: "卸载未完成",
            message: "Mole 没有报告完整成功，应用可能仍然保留，或只处理了部分文件。请查看下方中文结果；也可以使用“在终端中继续…”处理剩余项目。",
            icon: "exclamationmark.triangle.fill",
            badge: "需要处理",
            badgeIcon: "exclamationmark.triangle.fill",
            tint: .mdAmber,
            background: .mdAmberBg
        )
    }

    // MARK: - Shared

    private var logCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Text(execution.outcome == nil ? "实时输出 · 中文翻译" : "卸载结果 · 中文翻译")
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                if execution.outcome == nil {
                    ProgressView()
                        .controlSize(.mini)
                        .scaleEffect(0.65)
                }
                Spacer()
                Button("复制中文") { MDClipboard.copy(execution.logText) }
                    .buttonStyle(MDQuietButtonStyle())
                if !execution.succeeded {
                    Button(showEnglishRaw ? "收起英文原文" : "查看英文原文") {
                        withAnimation(.easeInOut(duration: 0.16)) { showEnglishRaw.toggle() }
                    }
                    .buttonStyle(MDQuietButtonStyle(tint: .mdSecondary))
                }
            }
            MDTerminalOutput(text: execution.logText, maxHeight: 360)
            if showEnglishRaw, !execution.succeeded {
                MDTerminalOutput(text: MoleTerminalText.plainText(execution.rawOutput), maxHeight: 220)
            }
        }
        .mdCard(padding: 16, radius: 17)
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10.5, weight: .medium))
            Text("卸载仍由 Mole 执行并校验；MoleDesk 不读取或保存你的密码。")
                .font(.system(size: 10.5))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.mdTertiary)
        .padding(.horizontal, 2)
    }

    private func durationText(_ duration: TimeInterval) -> String {
        if duration >= 60 {
            return String(format: "%d 分 %02d 秒", Int(duration) / 60, Int(duration) % 60)
        }
        return String(format: "%.1f 秒", duration)
    }
}

private struct OutcomePresentation {
    let title: String
    let message: String
    let icon: String
    let badge: String
    let badgeIcon: String
    let tint: Color
    let background: Color
}
