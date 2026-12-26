import SwiftUI

/// SwiftUI 글꼴 토큰. 모두 Dynamic Type을 따르고, 기본 글자 크기(Large)에서 적힌 크기 그대로다
public enum AppFont {
    public enum Weight: String, Sendable {
        case regular = "PretendardJP-Regular"
        case medium = "PretendardJP-Medium"
        case semibold = "PretendardJP-SemiBold"
        case bold = "PretendardJP-Bold"
    }

    /// 이름 있는 굵기·크기 조합
    public struct Style: Sendable {
        let weight: Weight
        let size: CGFloat

        static let largeDisplay = Self(weight: .bold, size: 32)
        static let display = Self(weight: .bold, size: 28)
        static let screenTitle = Self(weight: .semibold, size: 28)
        static let title1 = Self(weight: .bold, size: 24)
        static let title2 = Self(weight: .semibold, size: 20)
        public static let title3 = Self(weight: .semibold, size: 18)
        static let headline = Self(weight: .semibold, size: 17)
        static let body = Self(weight: .regular, size: 16)
        static let bodyEmphasis = Self(weight: .semibold, size: 16)
        static let label = Self(weight: .medium, size: 14)
        static let footnote = Self(weight: .regular, size: 14)
        static let caption = Self(weight: .regular, size: 10)
    }

    public static func scaled(_ weight: Weight, size: CGFloat, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: textStyle)
    }

    public static func scaled(_ style: Style, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        scaled(style.weight, size: style.size, relativeTo: textStyle)
    }

    public static var largeDisplay: Font { scaled(.largeDisplay, relativeTo: .largeTitle) }
    public static var display: Font { scaled(.display, relativeTo: .largeTitle) }
    public static var screenTitle: Font { scaled(.screenTitle, relativeTo: .largeTitle) }
    public static var title1: Font { scaled(.title1, relativeTo: .title) }
    public static var title2: Font { scaled(.title2, relativeTo: .title2) }
    public static var title3: Font { scaled(.title3, relativeTo: .headline) }
    public static var headline: Font { scaled(.headline, relativeTo: .headline) }
    public static var body: Font { scaled(.body) }
    public static var bodyEmphasis: Font { scaled(.bodyEmphasis) }
    public static var label: Font { scaled(.label, relativeTo: .subheadline) }
    public static var footnote: Font { scaled(.footnote, relativeTo: .footnote) }
    public static var caption: Font { scaled(.caption, relativeTo: .caption) }
}
