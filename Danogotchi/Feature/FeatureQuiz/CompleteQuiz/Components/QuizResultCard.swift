import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

/// 점수·정답/오답 개수·획득 경험치 요약 카드
struct QuizResultCard: View {
    let store: StoreOf<CompleteQuizFeature>

    var body: some View {
        let result = store.result
        VStack(spacing: 0) {
            Text(verbatim: "\(result.correct) / \(result.total)")
                .font(AppFont.largeDisplay)
                .foregroundStyle(AppColor.textPrimary)
                .padding(.top, AppSpacing.space32)
            Text(store.summaryText)
                .font(AppFont.label)
                .foregroundStyle(AppColor.textSecondary)
                .padding(.top, AppSpacing.space8)

            divider
                .frame(height: AppBorder.thin)
                .padding(.top, AppSpacing.space24)
            HStack(spacing: AppSpacing.space16) {
                QuizResultCountItem(
                    caption: String(localized: "정답"),
                    count: String(localized: "\(result.correct)개"),
                    dot: AppColor.appGreen
                )
                divider.frame(width: AppBorder.thin, height: 40)
                QuizResultCountItem(
                    caption: String(localized: "오답"),
                    count: String(localized: "\(result.total - result.correct)개"),
                    dot: AppColor.appRed
                )
            }
            .padding(.top, AppSpacing.space20)

            divider
                .frame(height: AppBorder.thin)
                .padding(.top, AppSpacing.space20)
            QuizResultCountItem(
                caption: String(localized: "획득 경험치"),
                count: "+\(result.experience.total) EXP",
                dot: AppColor.butter
            )
            .padding(.top, AppSpacing.space20)
            .padding(.bottom, AppSpacing.space32)
        }
        .centeredLinesWhenEnlarged()
        .padding(.horizontal, AppSpacing.space24)
        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: AppRadius.radius30))
        .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: AppRadius.radius30)
    }

    private var divider: Color {
        AppColor.outline.opacity(0.12)
    }
}

#if DEBUG
    #Preview("QuizResultCard") {
        QuizResultCard(store: Store(initialState: CompleteQuizFeature.State(result: QuizResult(
            correct: 17, total: 20, incorrectWords: [], experience: ExperienceGain(earned: 340, perfectBonus: 0)
        ))) {
            CompleteQuizFeature()
        })
        .padding(AppSpacing.space24)
        .background(AppColor.background)
    }
#endif
