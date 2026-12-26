import DesignSystem
import SwiftUI

/// 관심 주제 화면의 제목과 설명
struct OnboardingInterestHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space8) {
            Text("관심 있는 주제를 골라주세요")
                .font(AppFont.screenTitle)
                .foregroundStyle(AppColor.textPrimary)
            Text("선택한 주제로 학습을 시작해요. 나중에 언제든 바꿀 수 있어요.")
                .font(AppFont.footnote)
                .foregroundStyle(AppColor.textSecondary)
        }
        .padding(.bottom, AppSpacing.space24)
    }
}
