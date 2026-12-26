import SwiftUI
import AppKit

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        let r, g, b, a: Double
        switch hex.count {
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    static let mdCanvas = Color(hex: "#F3F5F1")
    static let mdCard = Color.white
    static let mdInk = Color(hex: "#17261F")
    static let mdSecondary = Color(hex: "#6A7A72")
    static let mdTertiary = Color(hex: "#95A29C")
    static let mdLine = Color(hex: "#E4EAE4")
    static let mdAccent = Color(hex: "#187A5B")
    static let mdAccentDark = Color(hex: "#0E5C43")
    static let mdAccentBright = Color(hex: "#38C497")
    static let mdMint = Color(hex: "#E2F3EA")
    static let mdMintSoft = Color(hex: "#F1F9F5")
    static let mdAmber = Color(hex: "#BA7A18")
    static let mdAmberBg = Color(hex: "#FFF3DA")
    static let mdRed = Color(hex: "#C45142")
    static let mdRedBg = Color(hex: "#FDECE8")
    static let mdBlue = Color(hex: "#3877B2")
    static let mdBlueBg = Color(hex: "#E8F1FA")
    static let mdSidebarTop = Color(hex: "#0C2921")
    static let mdSidebarBottom = Color(hex: "#123D31")
    static let mdTerminal = Color(hex: "#11221C")
}

enum MDMetrics {
    static let sidebarWidth: CGFloat = 226
    static let contentMaxWidth: CGFloat = 1240
    static let pagePadding: CGFloat = 30
    static let cardRadius: CGFloat = 20
}

struct MDPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var tint: Color = .mdAccent
    var icon: String? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(configuration.isPressed ? tint.opacity(0.82) : tint)
            )
            .shadow(color: tint.opacity(isEnabled && !configuration.isPressed ? 0.18 : 0.04), radius: 8, x: 0, y: 4)
            .opacity(isEnabled ? (configuration.isPressed ? 0.92 : 1) : 0.42)
    }
}

struct MDSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var tint: Color = .mdInk

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 15)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.mdLine, lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(configuration.isPressed ? 0.01 : 0.035), radius: 6, x: 0, y: 3)
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.42)
    }
}

struct MDQuietButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var tint: Color = .mdAccent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(tint.opacity(configuration.isPressed ? 0.14 : 0.07))
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.4)
    }
}

struct MDDestructiveButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(configuration.isPressed ? Color.mdRed.opacity(0.8) : Color.mdRed)
            )
            .shadow(color: Color.mdRed.opacity(0.16), radius: 8, x: 0, y: 4)
            .opacity(isEnabled ? 1 : 0.42)
    }
}

private struct MDCardModifier: ViewModifier {
    let padding: CGFloat
    let radius: CGFloat
    let tint: Color?

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(tint ?? Color.mdCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.black.opacity(0.045), lineWidth: 1)
            )
            .shadow(color: Color(hex: "#183A2C").opacity(0.045), radius: 16, x: 0, y: 6)
    }
}

extension View {
    func mdCard(padding: CGFloat = 20, radius: CGFloat = MDMetrics.cardRadius, tint: Color? = nil) -> some View {
        modifier(MDCardModifier(padding: padding, radius: radius, tint: tint))
    }
}

enum MDFormat {
    static func bytes(_ value: Int64?, style: ByteCountFormatter.CountStyle = .file) -> String {
        guard let value else { return "—" }
        return ByteCountFormatter.string(fromByteCount: value, countStyle: style)
    }

    static func bytes(_ value: Double?, style: ByteCountFormatter.CountStyle = .file) -> String {
        guard let value else { return "—" }
        return bytes(Int64(value), style: style)
    }

    static func percent(_ value: Double?, digits: Int = 0) -> String {
        guard let value, value.isFinite else { return "—" }
        return String(format: "%.\(digits)f%%", value)
    }

    static func speed(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        if value < 0.005 { return "0.00 MB/s" }
        if value >= 100 { return String(format: "%.0f MB/s", value) }
        return String(format: "%.2f MB/s", value)
    }

    static func integer(_ value: Int?) -> String {
        guard let value else { return "—" }
        return NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal)
    }

    static func integer(_ value: Int64?) -> String {
        guard let value else { return "—" }
        return NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal)
    }

    static func abridgedPath(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path == home { return "~" }
        if path.hasPrefix(home + "/") {
            return "~" + String(path.dropFirst(home.count))
        }
        return path
    }

    static func relativeTime(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return "—" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: now)
    }

    static func clock(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    static func friendlyDate(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "—" }
        if let date = MDDateParser.parse(raw) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = Calendar.current.isDateInToday(date) ? "今天 HH:mm" : "M月d日 HH:mm"
            return formatter.string(from: date)
        }
        return raw
    }
}

enum MDDateParser {
    private static let sessionFormatters: [DateFormatter] = {
        let formats = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm"]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = .current
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let isoFormatters: [ISO8601DateFormatter] = {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return [fractional, plain]
    }()

    static func parse(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        for formatter in isoFormatters {
            if let date = formatter.date(from: raw) { return date }
        }
        for formatter in sessionFormatters {
            if let date = formatter.date(from: raw) { return date }
        }
        let compact = DateFormatter()
        compact.locale = Locale(identifier: "en_US_POSIX")
        compact.timeZone = .current
        compact.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
        return compact.date(from: raw)
    }
}

enum MDClipboard {
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
