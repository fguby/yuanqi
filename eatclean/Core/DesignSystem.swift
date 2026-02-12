import SwiftUI

enum AppPalette {
    private static var accent: ThemeAccent { ThemeManager.shared.accent }

    static var green: Color { accent.primary }
    static var deepGreen: Color { accent.secondary }
    static var primarySoft: Color { accent.soft }
    static let blue = Color(hex: 0x3B82F6)
    static let orange = Color(hex: 0xF59E0B)
    static let bg = Color(hex: 0xF5F7FB)
    static let bgAlt = Color(hex: 0xF0F5FF)
    static let card = Color.white
    static let cardAlt = Color(hex: 0xF7F9FC)
    static let border = Color(hex: 0xE2E8F0)
    static let shadow = Color(hex: 0x0F172A)
    static let textPrimary = Color(hex: 0x1F2937)
    static let textSecondary = Color(hex: 0x6B7280)
    static let textTertiary = Color(hex: 0x94A3B8)
    static let danger = Color(hex: 0xEF4444)

    static var pageGradient: LinearGradient {
        LinearGradient(
            colors: [accent.pageStart, accent.pageMiddle, accent.pageEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [accent.soft, accent.pageEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var primaryHeroGradient: LinearGradient {
        LinearGradient(
            colors: [accent.primary, accent.secondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func themedPageGradient(for scheme: ColorScheme) -> LinearGradient {
        if scheme == .dark {
            return LinearGradient(
                colors: [
                    Color(hex: 0x0D1420),
                    Color(hex: 0x111D2C),
                    Color(hex: 0x0B1624)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return pageGradient
    }

    static func themedCardBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x141F2E) : Color.white
    }

    static func themedCardAltBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1A273A) : Color(hex: 0xF7FAFF)
    }

    static func themedBorder(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color(hex: 0xDDE7F5)
    }

    static func themedShadow(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.45) : Color(hex: 0x0F172A).opacity(0.12)
    }

    static func themedTextPrimary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xE7F0FF) : Color(hex: 0x1B2B44)
    }

    static func themedTextSecondary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x93A6C1) : Color(hex: 0x667E9C)
    }

    static func themedTextTertiary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x7E92AE) : Color(hex: 0x8AA0BA)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct AppCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: colorScheme == .dark
                        ? [Color(hex: 0x182335), Color(hex: 0x111B2A)]
                        : [Color.white, Color(hex: 0xF8FBFF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1)
            )
            .shadow(color: AppPalette.themedShadow(for: colorScheme), radius: 14, x: 0, y: 8)
    }
}

struct AppPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                AppPalette.primaryHeroGradient
                    .opacity(configuration.isPressed ? 0.8 : 1.0),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct AppSecondaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(AppPalette.themedTextPrimary(for: colorScheme))
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                (configuration.isPressed
                    ? AppPalette.themedCardAltBackground(for: colorScheme).opacity(0.8)
                    : AppPalette.themedCardAltBackground(for: colorScheme)),
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
    }
}

struct AppSectionTitle: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(AppPalette.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
