import DesignSystem
import SwiftUI

/// 4지선다 답안 버튼 모양, 정답 공개 시 correct·wrong으로 바뀐다. 눌림·비활성에서도 색을 바꾸지 않는다(UIKit 버튼과 같음)
struct ChoiceButtonStyle: ButtonStyle {
    enum Kind {
        case idle
        case correct
        case wrong
    }

    let kind: Kind

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.title2)
            .foregroundStyle(kind == .idle ? AppColor.textPrimary : AppColor.white)
            .centeredLinesWhenEnlarged()
            .padding(dynamicTypeSize > .large ? AppSpacing.space8 : 0)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(background, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
            .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: AppRadius.radius20)
    }

    private var background: Color {
        switch kind {
        case .idle: AppColor.surface
        case .correct: AppColor.appGreen
        case .wrong: AppColor.appRed
        }
    }
}

#if DEBUG
    #Preview("ChoiceButtonStyle") {
        VStack(spacing: AppSpacing.space12) {
            Button("여행") {}.buttonStyle(ChoiceButtonStyle(kind: .idle))
            Button("준비하다") {}.buttonStyle(ChoiceButtonStyle(kind: .correct))
            Button("순간") {}.buttonStyle(ChoiceButtonStyle(kind: .wrong))
        }
        .padding(AppSpacing.space24)
        .background(AppColor.background)
    }
#endif
