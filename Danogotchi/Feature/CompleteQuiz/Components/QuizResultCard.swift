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
                QuizResultCountItem(caption: String(localized: "정답"), count: correctText, dot: AppColor.appGreen)
                divider.frame(width: AppBorder.thin, height: 40)
                QuizResultCountItem(caption: String(localized: "오답"), count: incorrectText, dot: AppColor.appRed)
            }
            .padding(.top, AppSpacing.space20)

            divider
                .frame(height: AppBorder.thin)
                .padding(.top, AppSpacing.space20)
            QuizResultCountItem(caption: String(localized: "획득 경험치"), count: experienceText, dot: AppColor.butter)
                .padding(.top, AppSpacing.space20)
                .padding(.bottom, AppSpacing.space32)
        }
        .centeredLinesWhenEnlarged()
        .padding(.horizontal, AppSpacing.space24)
        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: 30))
        .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: 30)
    }

    // swiftlint:disable:next swiftui_view_helper - 한 body에서 크기만 바꿔 세 번 쓰는 구분선 색
    private var divider: some View {
        AppColor.outline.opacity(0.12)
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
