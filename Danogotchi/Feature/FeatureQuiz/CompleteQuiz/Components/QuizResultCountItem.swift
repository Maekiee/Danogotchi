import DesignSystem
import SwiftUI

/// 색 점이 붙은 항목 이름과 그 값
struct QuizResultCountItem: View {
    let caption: String
    let count: String
    let dot: Color

    var body: some View {
        VStack(spacing: AppSpacing.space4) {
            HStack(spacing: AppSpacing.space4) {
                Circle().fill(dot).frame(width: 8, height: 8)
                Text(caption)
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textSecondary)
            }
            Text(count)
                .font(AppFont.title2)
                .foregroundStyle(AppColor.textPrimary)
        }
        .frame(maxWidth: .infinity)
    }
}
