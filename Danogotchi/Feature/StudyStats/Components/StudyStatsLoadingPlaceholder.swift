import SwiftUI

/// 처음 읽는 동안 보이는 진행 표시와 빈 카드 자리
struct StudyStatsLoadingPlaceholder: View {
    var body: some View {
        VStack(spacing: AppSpacing.space16) {
            ProgressView("학습 기록을 불러오고 있어요.").padding()
            ForEach(0..<3) { _ in
                RoundedRectangle(cornerRadius: AppRadius.radius16)
                    .fill(AppColor.gray45.opacity(0.12)).frame(height: 150)
                    .accessibilityHidden(true)
            }
        }.frame(maxWidth: .infinity)
    }
}
