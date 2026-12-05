import Foundation

/// 관심사 카드 1장, isSelected로 diffable 변경 감지
struct OnboardingInterestItem: Hashable {
    let topic: BookTopic
    let isSelected: Bool
}
