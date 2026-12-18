import SwiftUI

/// 레벨과 경험치 게이지
struct PetExperienceView: View {
    let level: Int
    let progress: Double
    let isMaxLevel: Bool

    var body: some View {
        let percent = Int(progress * 100)
        VStack(spacing: AppSpacing.space8) {
            HStack {
                Text(verbatim: "Lv. \(level)")
                    .font(AppFont.bodyEmphasis)
                    .foregroundStyle(AppColor.textPrimary)
                Spacer()
                Text(verbatim: "\(percent)%")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textSecondary)
            }
            CustomProgressView(progress: progress)
                .frame(height: 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("경험치")
        .accessibilityValue(
            isMaxLevel
                ? String(localized: "레벨 \(level), 최고 레벨")
                : String(localized: "레벨 \(level), \(percent)퍼센트")
        )
        .accessibilityIdentifier("pet.experience")
    }
}
