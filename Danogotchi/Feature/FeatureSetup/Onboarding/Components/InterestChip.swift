import DesignSystem
import Domain
import SwiftUI

/// 관심 주제 한 칸
struct InterestChip: View {
    let topic: BookTopic
    let isSelected: Bool

    var body: some View {
        HStack(spacing: AppSpacing.space4) {
            Image(decorative: topic.icon)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
            Text(verbatim: topic.title)
                .font(AppFont.label)
        }
        .foregroundStyle(isSelected ? AppColor.textPrimary : AppColor.gray60)
        .padding(.horizontal, AppSpacing.space12)
        .padding(.vertical, AppSpacing.space4)
        .frame(minHeight: 36)
        .background(isSelected ? topic.color : AppColor.card, in: Capsule())
        .overlay(Capsule().strokeBorder(isSelected ? AppColor.textPrimary : AppColor.gray30, lineWidth: AppBorder.regular))
        .contentShape(Rectangle().inset(by: -AppSpacing.space4))
    }
}
