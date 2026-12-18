import SwiftUI

/// 카드 아래쪽의 학습 횟수와 정답률
struct CardBlurStats: View {
    let learningCount: Int
    let progress: Double

    var body: some View {
        HStack(alignment: .bottom) {
            Text("\(learningCount)번 학습")
                .font(AppFont.footnote)

            Spacer(minLength: AppSpacing.space8)

            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(Int(progress * 100))")
                    .font(AppFont.largeDisplay)
                Text("%")
                    .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
            }
        }
        .foregroundStyle(.white)
    }
}
