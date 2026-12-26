import Foundation

/// 온보딩에서 다음에 할 단계
public enum OnboardingProgress: Equatable, Sendable {
    case needsTheme
    case needsPet
    case completed
}
