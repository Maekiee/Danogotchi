import SwiftUI

/// SwiftUI 색 토큰 (Assets 컬러셋을 읽음)
enum AppColor {
    // MARK: - Palette (Assets 컬러셋과 1:1, white·black은 다크 모드에서도 바뀌지 않는 배경 위에서만)

    static let coral = Color(ColorResource.coral)
    static let sage = Color(ColorResource.sage)
    static let sky = Color(ColorResource.sky)
    static let lavender = Color(ColorResource.lavender)
    static let butter = Color(ColorResource.butter)
    static let ocean = Color(ColorResource.ocean)
    static let grass = Color(ColorResource.grass)

    static let white = Color(ColorResource.paletteWhite)
    static let black = Color(ColorResource.paletteBlack)
    static let gray15 = Color(ColorResource.gray15)
    static let gray30 = Color(ColorResource.gray30)
    static let gray45 = Color(ColorResource.gray45)
    static let gray60 = Color(ColorResource.gray60)
    static let gray75 = Color(ColorResource.gray75)
    static let gray90 = Color(ColorResource.gray90)

    // MARK: - Semantic (의미 토큰, 팔레트보다 먼저 사용)

    static let background = Color(ColorResource.background)
    static let textPrimary = Color(ColorResource.text)
    static let textSecondary = Color(ColorResource.textSecondary)
    static let card = Color(ColorResource.card)
    static let surface = Color(ColorResource.surface)
    static let groupedBackground = Color(ColorResource.groupedBackground)
    static let outline = Color(ColorResource.outline)
    static let inverse = Color(ColorResource.inverse)
    static let onInverse = Color(ColorResource.onInverse)
    static let imagePlaceholder = Color(ColorResource.imagePlaceholder)
    static let primary = ocean
    static let error = appRed

    // MARK: - Legacy

    static let appWhite = Color(ColorResource.appWhite)
    static let appGreen = Color(ColorResource.appGreen)
    static let appRed = Color(ColorResource.appRed)

    // MARK: - Derived

    static func pastel(for seed: String) -> Color {
        Color(hue: Double(abs(seed.hashValue % 300)) / 360.0, saturation: 0.30, brightness: 0.95)
    }
}
