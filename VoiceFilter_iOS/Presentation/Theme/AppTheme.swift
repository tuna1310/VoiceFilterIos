import SwiftUI
import UIKit

public enum AppTheme {
    public static let backgroundLight = Color(hex: 0xF8F9FD)
    public static let surfaceWhite = Color(hex: 0xFFFFFF)
    public static let primaryBlue = Color(hex: 0x2F80ED)
    public static let primaryBlueDark = Color(hex: 0x1C68C5)
    public static let heroGradientEnd = Color(hex: 0x4FC3F7)
    public static let chipInactiveBg = Color(hex: 0xEBF3FE)
    public static let chipInactiveText = Color(hex: 0x829AC4)
    public static let textPrimary = Color(hex: 0x1A1D1F)
    public static let textSecondary = Color(hex: 0x71767B)
    public static let borderLight = Color(hex: 0xE2E8F0)

    public static let levelBeginner = Color(hex: 0x29B6F6)
    public static let levelIntermediate = Color(hex: 0xFFA726)
    public static let levelExpert = Color(hex: 0xEF5350)

    public static let tabIntermediateBg = Color(hex: 0xFFF3E0)
    public static let tabIntermediateText = Color(hex: 0xE65100)
    public static let tabExpertBg = Color(hex: 0xFFEBEE)
    public static let tabExpertText = Color(hex: 0xD32F2F)

    public static let runwayLime = Color(hex: 0xAEEA00)
    public static let successGreen = Color(hex: 0x10B981)
    public static let neonGreen = Color(hex: 0x00FF66)
    public static let neonCyan = Color(hex: 0x00E5FF)
    public static let errorRed = Color(hex: 0xFF1744)
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

public extension Subject {
    var cardColor: Color { Color(hex: cardHex) }
    var cardUIColor: UIColor { UIColor(hex: cardHex) }
    var pastelBgColor: Color { Color(hex: pastelBgHex) }

    func localizedTitle(_ lang: AppLanguage) -> String {
        lang == .vietnamese ? titleVi : titleEn
    }
}

public extension DifficultyLevel {
    var badgeColor: Color {
        switch self {
        case .basic: return AppTheme.levelBeginner
        case .medium: return AppTheme.levelIntermediate
        case .advanced: return AppTheme.levelExpert
        }
    }

    func localizedLabel(_ lang: AppLanguage) -> String {
        lang == .vietnamese ? labelVi : labelEn
    }
}

public extension GameModeType {
    func localizedTitle(_ lang: AppLanguage) -> String {
        lang == .vietnamese ? titleVi : titleEn
    }

    func localizedDescription(_ lang: AppLanguage) -> String {
        lang == .vietnamese ? descriptionVi : descriptionEn
    }
}
