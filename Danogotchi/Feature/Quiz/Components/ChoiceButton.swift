import SwiftUI

/// 4지선다 답안 버튼, 정답 공개 시 correct·wrong으로 바뀐다
struct ChoiceButton: View {
    enum Style {
        case idle
        case correct
        case wrong
    }

    let title: String
    let style: Style
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(ChoiceButtonStyle(style: style))
    }
}

/// 눌림·비활성에서도 색을 바꾸지 않는다(UIKit 버튼과 같음)
private struct ChoiceButtonStyle: ButtonStyle {
    let style: ChoiceButton.Style

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.title2)
            .foregroundStyle(style == .idle ? AppColor.textPrimary : .white)
            .centeredLinesAtAccessibilitySizes()
            .padding(dynamicTypeSize.isAccessibilitySize ? AppSpacing.space8 : 0)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(background, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
            .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: AppRadius.radius20)
    }

    private var background: Color {
        switch style {
        case .idle: AppColor.surface
        case .correct: AppColor.appGreen
        case .wrong: AppColor.appRed
        }
    }
}

#if DEBUG
    #Preview("ChoiceButton") {
        VStack(spacing: AppSpacing.space12) {
            ChoiceButton(title: "여행", style: .idle) {}
            ChoiceButton(title: "준비하다", style: .correct) {}
            ChoiceButton(title: "순간", style: .wrong) {}
        }
        .padding(AppSpacing.space24)
        .background(AppColor.background)
    }
#endif
