import SwiftUI

/// 점수·정답/오답 개수·획득 경험치 요약 카드
struct QuizResultCard: View {
    let scoreText: String
    let summaryText: String
    let correctText: String
    let incorrectText: String
    let experienceText: String

    var body: some View {
        VStack(spacing: 0) {
            Text(scoreText)
                .font(AppFont.largeDisplay)
                .foregroundStyle(AppColor.textPrimary)
                .padding(.top, AppSpacing.space32)
            Text(summaryText)
                .font(AppFont.label)
                .foregroundStyle(AppColor.textSecondary)
                .padding(.top, AppSpacing.space8)

            divider
                .frame(height: AppBorder.thin)
                .padding(.top, AppSpacing.space24)
            HStack(spacing: AppSpacing.space16) {
                countItem(String(localized: "정답"), correctText, dot: AppColor.appGreen)
                divider.frame(width: AppBorder.thin, height: 40)
                countItem(String(localized: "오답"), incorrectText, dot: AppColor.appRed)
            }
            .padding(.top, AppSpacing.space20)

            divider
                .frame(height: AppBorder.thin)
                .padding(.top, AppSpacing.space20)
            countItem(String(localized: "획득 경험치"), experienceText, dot: AppColor.butter)
                .padding(.top, AppSpacing.space20)
                .padding(.bottom, AppSpacing.space32)
        }
        .centeredLinesAtAccessibilitySizes()
        .padding(.horizontal, AppSpacing.space24)
        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: 30))
        .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: 30)
    }

    private var divider: some View {
        AppColor.outline.opacity(0.12)
    }

    private func countItem(_ caption: String, _ count: String, dot: Color) -> some View {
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

#if DEBUG
    #Preview("QuizResultCard") {
        QuizResultCard(scoreText: "17 / 20", summaryText: "20개를 학습했어요",
                       correctText: "17개", incorrectText: "3개", experienceText: "+340 EXP")
            .padding(AppSpacing.space24)
            .background(AppColor.background)
    }
#endif
