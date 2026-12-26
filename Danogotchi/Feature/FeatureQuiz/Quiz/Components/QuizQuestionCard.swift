import DesignSystem
import SwiftUI

/// 문제 단어 카드, 배경색은 단어마다 다르다
struct QuizQuestionCard: View {
    let text: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Text(text)
            .font(AppFont.title1)
            .foregroundStyle(AppColor.black)
            .accessibilityIdentifier("quiz.question")
            .centeredLinesWhenEnlarged()
            .padding(dynamicTypeSize > .large ? AppSpacing.space16 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(AppColor.background)
                    .overlay(Circle().strokeBorder(AppColor.black, lineWidth: AppBorder.regular))
                    .frame(width: 24, height: 24)
                    .padding(AppSpacing.space16)
            }
            .background(AppColor.pastel(for: text), in: RoundedRectangle(cornerRadius: AppRadius.radius30))
            .roundedBorder(AppColor.black, width: AppBorder.regular, radius: AppRadius.radius30)
    }
}

#if DEBUG
    #Preview("QuizQuestionCard") {
        QuizQuestionCard(text: "journey")
            .frame(height: 160)
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
