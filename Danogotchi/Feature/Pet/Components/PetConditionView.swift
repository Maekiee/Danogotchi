import SwiftUI

/// 체력 하트와 기분
struct PetConditionView: View {
    let hearts: [PetHeartFill]
    let hp: Double
    let moodTitle: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let heartBar = HeartBarView(hearts: hearts)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("체력")
            .accessibilityValue(String(localized: "\(Int(PetState.maxHP)) 중 \(Int(hp))"))
        let mood = Text(moodTitle)
            .font(AppFont.headline)
            .foregroundStyle(AppColor.textSecondary)
            .accessibilityIdentifier("pet.mood")
        // 기본보다 큰 글자에서 한 줄에 못 놓으면 하트 아래에 둔다
        ViewThatFits(in: .horizontal) {
            HStack(spacing: AppSpacing.space12) {
                heartBar
                Spacer(minLength: 0)
                mood
            }
            if dynamicTypeSize > .large {
                VStack(spacing: AppSpacing.space12) {
                    heartBar
                    mood.multilineTextAlignment(.center)
                }
            }
        }
    }
}
