import SwiftUI

/// SwiftUI 색 토큰 (Colors.xcassets의 컬러셋을 읽음)
public enum AppColor {
    // MARK: - Palette (Colors.xcassets의 컬러셋과 1:1, white·black은 다크 모드에서도 바뀌지 않는 배경 위에서만)

    static let coral = DesignSystemAsset.coral.swiftUIColor
    public static let sage = DesignSystemAsset.sage.swiftUIColor
    public static let sky = DesignSystemAsset.sky.swiftUIColor
    public static let lavender = DesignSystemAsset.lavender.swiftUIColor
    public static let butter = DesignSystemAsset.butter.swiftUIColor
    static let ocean = DesignSystemAsset.ocean.swiftUIColor
    public static let grass = DesignSystemAsset.grass.swiftUIColor

    public static let white = DesignSystemAsset.paletteWhite.swiftUIColor
    public static let black = DesignSystemAsset.paletteBlack.swiftUIColor
    static let gray15 = DesignSystemAsset.gray15.swiftUIColor
    public static let gray30 = DesignSystemAsset.gray30.swiftUIColor
    public static let gray45 = DesignSystemAsset.gray45.swiftUIColor
    public static let gray60 = DesignSystemAsset.gray60.swiftUIColor
    static let gray75 = DesignSystemAsset.gray75.swiftUIColor
    static let gray90 = DesignSystemAsset.gray90.swiftUIColor

    // MARK: - Semantic (의미 토큰, 팔레트보다 먼저 사용)

    public static let background = DesignSystemAsset.backgroundColor.swiftUIColor
    public static let textPrimary = DesignSystemAsset.textColor.swiftUIColor
    public static let textSecondary = DesignSystemAsset.textSecondary.swiftUIColor
    public static let card = DesignSystemAsset.card.swiftUIColor
    public static let surface = DesignSystemAsset.surface.swiftUIColor
    public static let groupedBackground = DesignSystemAsset.groupedBackground.swiftUIColor
    public static let outline = DesignSystemAsset.outline.swiftUIColor
    public static let inverse = DesignSystemAsset.inverse.swiftUIColor
    public static let onInverse = DesignSystemAsset.onInverse.swiftUIColor
    public static let imagePlaceholder = DesignSystemAsset.imagePlaceholder.swiftUIColor
    public static let primary = ocean
    public static let error = appRed

    // MARK: - Legacy

    public static let appWhite = DesignSystemAsset.appWhite.swiftUIColor
    public static let appGreen = DesignSystemAsset.appGreen.swiftUIColor
    public static let appRed = DesignSystemAsset.appRed.swiftUIColor

    // MARK: - Derived

    public static func pastel(for seed: String) -> Color {
        Color(hue: Double(abs(seed.hashValue % 300)) / 360.0, saturation: 0.30, brightness: 0.95)
    }
}
