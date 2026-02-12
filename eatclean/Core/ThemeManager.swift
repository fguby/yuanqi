import SwiftUI
import Combine

enum ThemeAccent: String, Codable, CaseIterable {
    case blue
    case purple
    case green

    var title: String {
        switch self {
        case .blue: return "海盐蓝"
        case .purple: return "极光紫"
        case .green: return "薄荷绿"
        }
    }

    var primary: Color {
        switch self {
        case .blue: return Color(hex: 0x35B3FF)
        case .purple: return Color(hex: 0x9B7CFF)
        case .green: return Color(hex: 0x34C759)
        }
    }

    var secondary: Color {
        switch self {
        case .blue: return Color(hex: 0x1F7FEF)
        case .purple: return Color(hex: 0x6B4DFF)
        case .green: return Color(hex: 0x1EAF4A)
        }
    }

    var soft: Color {
        switch self {
        case .blue: return Color(hex: 0xE7F2FF)
        case .purple: return Color(hex: 0xEFE9FF)
        case .green: return Color(hex: 0xE6FAEC)
        }
    }

    var pageStart: Color {
        switch self {
        case .blue: return Color(hex: 0xF6FAFF)
        case .purple: return Color(hex: 0xFAF7FF)
        case .green: return Color(hex: 0xF5FFF8)
        }
    }

    var pageMiddle: Color {
        switch self {
        case .blue: return Color(hex: 0xEEF5FF)
        case .purple: return Color(hex: 0xF3EEFF)
        case .green: return Color(hex: 0xEDFAF2)
        }
    }

    var pageEnd: Color {
        switch self {
        case .blue: return Color(hex: 0xF8FBFF)
        case .purple: return Color(hex: 0xF8F4FF)
        case .green: return Color(hex: 0xF6FFF9)
        }
    }
}

enum ThemeAppearance: String, Codable, CaseIterable {
    case system
    case light
    case dark

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var accent: ThemeAccent
    @Published var appearance: ThemeAppearance
    @Published var refreshToken: Int = 0

    private let defaults = UserDefaults.standard

    private init() {
        let accentRaw = defaults.string(forKey: "theme_accent") ?? ThemeAccent.blue.rawValue
        let modeRaw = defaults.string(forKey: "theme_appearance") ?? ThemeAppearance.system.rawValue
        accent = ThemeAccent(rawValue: accentRaw) ?? .blue
        appearance = ThemeAppearance(rawValue: modeRaw) ?? .system
    }

    var preferredColorScheme: ColorScheme? {
        appearance.preferredColorScheme
    }

    func apply(accent: ThemeAccent, appearance: ThemeAppearance, persist: Bool = true) {
        let changed = self.accent != accent || self.appearance != appearance
        self.accent = accent
        self.appearance = appearance
        if persist {
            defaults.set(accent.rawValue, forKey: "theme_accent")
            defaults.set(appearance.rawValue, forKey: "theme_appearance")
            if changed {
                refreshToken &+= 1
            }
        }
    }

    func applyFromSettings(_ settings: ProfileSettings) {
        let settingAccent = ThemeAccent(rawValue: settings.themeAccent) ?? accent
        let settingAppearance = ThemeAppearance(rawValue: settings.themeAppearance) ?? appearance
        apply(accent: settingAccent, appearance: settingAppearance)
    }
}
