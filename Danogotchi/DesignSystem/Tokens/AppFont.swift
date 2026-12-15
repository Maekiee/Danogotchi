import SwiftUI

/// SwiftUI 글꼴 토큰. 이름 있는 토큰과 `font`는 고정 크기, `scaled`는 Dynamic Type을 따른다
enum AppFont {
    enum Weight: String {
        case regular = "PretendardJP-Regular"
        case medium = "PretendardJP-Medium"
        case semibold = "PretendardJP-SemiBold"
        case bold = "PretendardJP-Bold"
    }

    /// 이름 있는 굵기·크기 조합
    struct Style {
        let weight: Weight
        let size: CGFloat

        static let largeDisplay = Self(weight: .bold, size: 32)
        static let display = Self(weight: .bold, size: 28)
        static let screenTitle = Self(weight: .semibold, size: 28)
        static let title1 = Self(weight: .bold, size: 24)
        static let title2 = Self(weight: .semibold, size: 20)
        static let title3 = Self(weight: .semibold, size: 18)
        static let headline = Self(weight: .semibold, size: 17)
        static let body = Self(weight: .regular, size: 16)
        static let bodyEmphasis = Self(weight: .semibold, size: 16)
        static let label = Self(weight: .medium, size: 14)
        static let footnote = Self(weight: .regular, size: 14)
        static let caption = Self(weight: .regular, size: 10)
    }

    static func font(_ weight: Weight, size: CGFloat) -> Font {
        .custom(weight.rawValue, fixedSize: size)
    }

    static func scaled(_ weight: Weight, size: CGFloat, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: textStyle)
    }

    static func scaled(_ style: Style, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        scaled(style.weight, size: style.size, relativeTo: textStyle)
    }

    static var largeDisplay: Font { fixed(.largeDisplay) }
    static var display: Font { fixed(.display) }
    static var screenTitle: Font { fixed(.screenTitle) }
    static var title1: Font { fixed(.title1) }
    static var title2: Font { fixed(.title2) }
    static var title3: Font { fixed(.title3) }
    static var headline: Font { fixed(.headline) }
    static var body: Font { fixed(.body) }
    static var bodyEmphasis: Font { fixed(.bodyEmphasis) }
    static var label: Font { fixed(.label) }
    static var footnote: Font { fixed(.footnote) }
    static var caption: Font { fixed(.caption) }

    private static func fixed(_ style: Style) -> Font {
        font(style.weight, size: style.size)
    }
}
