import SwiftUI

/// 단어와 정답률을 보여 주는 학습 카드
struct WordAccuracyCard: View {
    let partTitle: String
    let countText: String
    let word: String
    let meaning: String
    let percent: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: AppSpacing.space8) {
                Text(partTitle)
                    .font(AppFont.label)
                    .padding(.horizontal, AppSpacing.space12)
                    .frame(minHeight: 24)
                    .overlay(Capsule().strokeBorder(AppColor.black, lineWidth: AppBorder.regular))
                Spacer(minLength: AppSpacing.space8)
                Text(countText)
                    .font(AppFont.footnote)
                    .multilineTextAlignment(.trailing)
            }
            Spacer(minLength: AppSpacing.space24)
            HStack(alignment: .bottom, spacing: AppSpacing.space12) {
                VStack(alignment: .leading, spacing: AppSpacing.space4) {
                    Text(word)
                        .font(AppFont.title1)
                    Text(meaning)
                        .font(AppFont.footnote)
                }
                Spacer(minLength: AppSpacing.space8)
                Text("\(percent)%")
                    .font(AppFont.largeDisplay)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
        .padding(AppSpacing.space18)
        .foregroundStyle(AppColor.black)
        .background(AppColor.pastel(for: word))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
    #Preview("WordAccuracyCard") {
        WordAccuracyCard(partTitle: "명사", countText: "정답 3회", word: "journey", meaning: "여행", percent: 75)
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
