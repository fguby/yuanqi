import SwiftUI

enum AppPalette {
    static let green = Color(hex: 0x22C55E)
    static let deepGreen = Color(hex: 0x16A34A)
    static let primarySoft = Color(hex: 0xDFF7E7)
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

    static let pageGradient = LinearGradient(
        colors: [Color(hex: 0xFFFFFF), Color(hex: 0xF3F8FF), Color(hex: 0xF6FFF7)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0xE8F2FF), Color(hex: 0xF4FBFF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let primaryHeroGradient = LinearGradient(
        colors: [Color(hex: 0x22C55E), Color(hex: 0x16A34A)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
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
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppPalette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppPalette.border, lineWidth: 1)
            )
            .shadow(color: AppPalette.shadow.opacity(0.08), radius: 14, x: 0, y: 8)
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
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(AppPalette.textPrimary)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background((configuration.isPressed ? AppPalette.cardAlt.opacity(0.8) : AppPalette.cardAlt), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.border, lineWidth: 1))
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
