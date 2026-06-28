import SwiftUI

enum AppTheme {
    static let background = Color(hex: 0x0D1021)
    static let surface = Color(hex: 0x171A2F)
    static let surfaceElevated = Color(hex: 0x20243D)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let accentPurple = Color(hex: 0x9B5CFF)
    static let accentBlue = Color(hex: 0x45A3FF)
    static let accentOrange = Color(hex: 0xFF9B45)
    static let accentPink = Color(hex: 0xFF5CA8)

    static let screenGradient = LinearGradient(
        colors: [background, Color(hex: 0x111633), background],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    init(hex: UInt, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension CommentCategory {
    var color: Color {
        switch self {
        case .emotion: AppTheme.accentPink
        case .lyrics: AppTheme.accentPurple
        case .vocal: Color(hex: 0x7CE7FF)
        case .guitar: AppTheme.accentOrange
        case .bass: AppTheme.accentBlue
        case .drums: Color(hex: 0xFF5B5B)
        case .performance: Color(hex: 0x6DE8A6)
        case .other: Color.white.opacity(0.75)
        }
    }
}
