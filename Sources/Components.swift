import SwiftUI
import AppKit

enum MDAppIcon {
    static var image: NSImage {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        if let image = NSImage(named: NSImage.applicationIconName) {
            return image
        }
        return NSImage(size: NSSize(width: 128, height: 128))
    }
}

struct MDLogoView: View {
    var size: CGFloat = 40

    var body: some View {
        Image(nsImage: MDAppIcon.image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}

struct MDSymbolBadge: View {
    let systemName: String
    var tint: Color = .mdAccent
    var background: Color = .mdMint
    var size: CGFloat = 38
    var iconSize: CGFloat = 15

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.31, style: .continuous)
                .fill(background)
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
    }
}

struct MDStatusPill: View {
    let text: String
    var tint: Color = .mdAccent
    var background: Color = .mdMint
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 9, weight: .bold))
            }
            Text(text)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule(style: .continuous).fill(background))
        .fixedSize()
    }
}

struct MDProgressBar: View {
    let value: Double
    var tint: Color = .mdAccent
    var height: CGFloat = 7

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(tint.opacity(0.12))
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.88), tint],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(height, proxy.size.width * min(max(value, 0), 1)))
            }
        }
        .frame(height: height)
    }
}

enum MDNoticeStyle {
    case info, warning, error, success

    var tint: Color {
        switch self {
        case .info: return .mdBlue
        case .warning: return .mdAmber
        case .error: return .mdRed
        case .success: return .mdAccent
        }
    }

    var background: Color {
        switch self {
        case .info: return .mdBlueBg
        case .warning: return .mdAmberBg
        case .error: return .mdRedBg
        case .success: return .mdMint
        }
    }

    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        case .success: return "checkmark.circle.fill"
        }
    }
}

struct MDNoticeBanner: View {
    let text: String
    var title: String? = nil
    var style: MDNoticeStyle = .info
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: style.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(style.tint)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                if let title {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mdInk)
                }
                Text(text)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mdInk.opacity(0.76))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 8)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(MDQuietButtonStyle(tint: style.tint))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(style.background)
        )
    }
}

struct MDCardTitle: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var tint: Color = .mdAccent

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if let icon {
                MDSymbolBadge(systemName: icon, tint: tint, background: tint.opacity(0.11), size: 32, iconSize: 13)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.mdSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct MDPageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    let trailing: Trailing

    init(title: String, subtitle: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.mdInk)
                Text(subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color.mdSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            trailing
        }
    }
}

extension MDPageHeader where Trailing == EmptyView {
    init(title: String, subtitle: String) {
        self.init(title: title, subtitle: subtitle) { EmptyView() }
    }
}

struct MDRefreshButton: View {
    var title: String = "刷新"
    var isLoading: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.72)
                        .frame(width: 14, height: 14)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                Text(title)
            }
        }
        .buttonStyle(MDSecondaryButtonStyle())
        .disabled(isLoading)
    }
}

struct MDLoadingBlock: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.small)
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.mdInk)
            if let detail {
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.mdSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
    }
}

struct MDEmptyHint: View {
    let systemName: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            MDSymbolBadge(systemName: systemName, tint: .mdSecondary, background: Color.mdCanvas, size: 46, iconSize: 18)
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.mdInk)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(Color.mdSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

struct MDHairline: View {
    var body: some View {
        Rectangle()
            .fill(Color.mdLine)
            .frame(height: 1)
    }
}

struct MDTerminalOutput: View {
    let text: String
    var maxHeight: CGFloat? = nil

    var body: some View {
        Group {
            if let maxHeight {
                ScrollView {
                    terminalText
                }
                .frame(maxHeight: maxHeight)
            } else {
                terminalText
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.mdTerminal)
        )
    }

    private var terminalText: some View {
        Text(text.isEmpty ? "（Mole 没有输出）" : text)
            .font(.system(size: 11.5, design: .monospaced))
            .foregroundStyle(Color(hex: "#D8E8DD"))
            .lineSpacing(4)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension PreviewTone {
    var tint: Color {
        switch self {
        case .eligible: return .mdAccent
        case .info: return .mdBlue
        case .ok: return .mdAccent
        case .skipped: return .mdAmber
        case .review: return Color(hex: "#8B63B8")
        case .warning: return .mdRed
        case .note: return .mdSecondary
        }
    }

    var background: Color {
        switch self {
        case .eligible, .ok: return .mdMint
        case .info: return .mdBlueBg
        case .skipped: return .mdAmberBg
        case .review: return Color(hex: "#F1EAF8")
        case .warning: return .mdRedBg
        case .note: return .mdCanvas
        }
    }

    var statusTitle: String {
        switch self {
        case .eligible: return "可清理"
        case .info: return "可执行"
        case .ok: return "无需处理"
        case .skipped: return "已跳过"
        case .review: return "建议人工复核"
        case .warning: return "需要留意"
        case .note: return "备注"
        }
    }
}

extension HistorySession {
    var displayTitle: String {
        switch commandToken.lowercased() {
        case "clean": return "清理会话"
        case "optimize": return "优化会话"
        case "uninstall": return "卸载应用"
        case "purge": return "构建产物清理"
        case "installer": return "安装包清理"
        case "slim": return "应用瘦身"
        case "update": return "更新 Mole"
        case "remove": return "移除 Mole"
        case "clean-dry-run": return "清理预览"
        case "optimize-dry-run": return "优化预览"
        case "purge-dry-run": return "构建产物预览"
        case "installer-dry-run": return "安装包预览"
        case "slim-dry-run": return "应用瘦身预览"
        default: return commandToken
        }
    }

    var displayIcon: String {
        switch commandToken.lowercased() {
        case "clean", "clean-dry-run": return "sparkles"
        case "optimize", "optimize-dry-run": return "wrench.and.screwdriver.fill"
        case "uninstall": return "trash.fill"
        case "purge", "purge-dry-run": return "hammer.fill"
        case "installer", "installer-dry-run": return "shippingbox.fill"
        case "slim", "slim-dry-run": return "arrow.down.right.and.arrow.up.left"
        case "update": return "arrow.triangle.2.circlepath"
        default: return "terminal.fill"
        }
    }

    var displayTint: Color {
        switch commandToken.lowercased() {
        case "clean", "clean-dry-run", "update": return .mdAccent
        case "optimize", "optimize-dry-run": return .mdAmber
        case "uninstall", "purge", "purge-dry-run": return .mdRed
        case "installer", "installer-dry-run", "slim", "slim-dry-run": return .mdBlue
        default: return .mdSecondary
        }
    }

    var displayBackground: Color {
        switch commandToken.lowercased() {
        case "clean", "clean-dry-run", "update": return .mdMint
        case "optimize", "optimize-dry-run": return .mdAmberBg
        case "uninstall", "purge", "purge-dry-run": return .mdRedBg
        case "installer", "installer-dry-run", "slim", "slim-dry-run": return .mdBlueBg
        default: return .mdCanvas
        }
    }
}
