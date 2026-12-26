import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    private let autoStart: Bool

    init(autoStart: Bool = true) {
        self.autoStart = autoStart
    }

    var body: some View {
        ZStack {
            Color.mdCanvas.ignoresSafeArea()
            if !model.bootstrapDone {
                LaunchView()
                    .transition(.opacity)
            } else if model.engine == nil {
                EngineMissingView()
                    .transition(.opacity)
            } else {
                HStack(spacing: 0) {
                    MDSidebarView()
                    content
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.mdCanvas)
                        .clipped()
                }
                .transition(.opacity)
            }
        }
        .frame(minWidth: 1060, minHeight: 700)
        .preferredColorScheme(.light)
        .task {
            if autoStart { await model.start() }
        }
        .alert(item: $model.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("好"))
            )
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.section {
        case .overview:
            OverviewView()
        case .clean:
            CleanView()
        case .analyze:
            AnalyzeView()
        case .optimize:
            OptimizeView()
        case .history:
            HistoryView()
        case .tools:
            ToolsView()
        }
    }
}

private struct LaunchView: View {
    @State private var animate = false

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.mdAccent.opacity(0.09))
                    .frame(width: 148, height: 148)
                    .scaleEffect(animate ? 1.08 : 0.94)
                MDLogoView(size: 104)
                    .shadow(color: Color.mdAccent.opacity(0.18), radius: 22, x: 0, y: 10)
            }
            VStack(spacing: 6) {
                Text("MoleDesk")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text("正在检测本机 Mole 引擎…")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color.mdSecondary)
            }
            ProgressView()
                .controlSize(.small)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

private struct EngineMissingView: View {
    @EnvironmentObject private var model: AppModel
    @State private var checking = false

    var body: some View {
        VStack(spacing: 20) {
            MDSymbolBadge(systemName: "exclamationmark.magnifyingglass", tint: .mdAmber, background: .mdAmberBg, size: 64, iconSize: 25)
            VStack(spacing: 8) {
                Text("还没有找到 Mole 引擎")
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(model.bootstrapError ?? "请确认 Mole 已正确安装。")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mdSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 500)
            }
            VStack(alignment: .leading, spacing: 7) {
                Text("在“终端”中安装免费的 Mole")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.mdSecondary)
                Text("brew install mole")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.mdInk)
                    .textSelection(.enabled)
            }
            .padding(16)
            .frame(width: 360, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.mdLine, lineWidth: 1))
            HStack(spacing: 10) {
                Button("复制安装命令") {
                    MDClipboard.copy("brew install mole")
                }
                .buttonStyle(MDSecondaryButtonStyle())
                Button {
                    checking = true
                    Task {
                        await model.retryBootstrap()
                        checking = false
                    }
                } label: {
                    HStack(spacing: 6) {
                        if checking { ProgressView().controlSize(.small).scaleEffect(0.7) }
                        Text("重新检测")
                    }
                }
                .buttonStyle(MDPrimaryButtonStyle())
                .disabled(checking)
            }
        }
        .padding(44)
        .frame(maxWidth: 640)
        .mdCard(padding: 0)
    }
}

private struct MDSidebarView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: [Color.mdSidebarTop, Color.mdSidebarBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.mdAccentBright.opacity(0.18), Color.clear],
                        center: .center,
                        startRadius: 4,
                        endRadius: 190
                    )
                )
                .frame(width: 380, height: 380)
                .offset(x: -24, y: -200)
            Circle()
                .fill(Color(hex: "#38C497").opacity(0.07))
                .frame(width: 300, height: 300)
                .offset(x: 96, y: 560)
                .blur(radius: 10)

            VStack(alignment: .leading, spacing: 0) {
                brand
                    .padding(.top, 42)
                    .padding(.horizontal, 20)

                Text("工作台")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.38))
                    .tracking(2)
                    .padding(.top, 34)
                    .padding(.bottom, 10)
                    .padding(.leading, 22)

                VStack(spacing: 5) {
                    ForEach(SidebarSection.allCases) { section in
                        SidebarNavButton(section: section, selected: model.section == section) {
                            model.section = section
                        }
                    }
                }
                .padding(.horizontal, 12)

                Spacer(minLength: 18)
                engineCard
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                privacyFoot
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }
            .frame(width: MDMetrics.sidebarWidth, alignment: .leading)
        }
        // The decorative glows are wider than the rail; left-align the stack
        // before clipping so they cannot pull the navigation off-screen.
        .frame(width: MDMetrics.sidebarWidth, alignment: .leading)
        .frame(maxHeight: .infinity)
        .clipped()
    }

    private var brand: some View {
        HStack(spacing: 10) {
            MDLogoView(size: 40)
                .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
            VStack(alignment: .leading, spacing: 1) {
                Text("MoleDesk")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)
                Text("开源清理工作台")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.48))
            }
        }
    }

    @ViewBuilder
    private var engineCard: some View {
        if let engine = model.engine {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    ZStack {
                        Circle().fill(Color.mdAccentBright.opacity(0.22)).frame(width: 16, height: 16)
                        Circle().fill(Color.mdAccentBright).frame(width: 6, height: 6)
                    }
                    Text("Mole \(engine.version)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.94))
                    Spacer()
                    Text(engine.origin.label)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }
                Text(engine.origin.detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.48))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.065))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.075), lineWidth: 1)
            )
        }
    }

    private var privacyFoot: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 10))
            Text("本机处理 · 无账号 · 无订阅")
                .font(.system(size: 10))
        }
        .foregroundStyle(Color.white.opacity(0.35))
    }
}

private struct SidebarNavButton: View {
    let section: SidebarSection
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: section.icon)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(selected ? Color(hex: "#88E5C4") : Color.white.opacity(hovering ? 0.8 : 0.58))
                    .frame(width: 22, height: 22)
                Text(section.title)
                    .font(.system(size: 13.5, weight: selected ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(selected ? Color.white : Color.white.opacity(hovering ? 0.9 : 0.7))
                Spacer(minLength: 0)
                if selected {
                    Circle()
                        .fill(Color(hex: "#88E5C4"))
                        .frame(width: 5, height: 5)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Color.white.opacity(0.115) : Color.white.opacity(hovering ? 0.055 : 0))
            )
            .overlay(alignment: .leading) {
                if selected {
                    Capsule()
                        .fill(Color(hex: "#88E5C4"))
                        .frame(width: 3, height: 19)
                        .offset(x: -1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeInOut(duration: 0.14), value: hovering)
        .animation(.easeInOut(duration: 0.16), value: selected)
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
