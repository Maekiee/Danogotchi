import DesignSystem
import SwiftUI

/// 학습 완료 화면의 버튼 모양
struct CompleteActionButtonStyle: ButtonStyle {
    enum Kind {
        case primary
        case secondary
        case text
    }

    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        switch kind {
        case .primary:
            configuration.label.modifier(CompleteOutlinedLabel(foreground: AppColor.onInverse, background: AppColor.inverse))
        case .secondary:
            configuration.label.modifier(CompleteOutlinedLabel(foreground: AppColor.textPrimary, background: AppColor.surface))
        case .text:
            configuration.label
                .font(AppFont.label)
                .foregroundStyle(AppColor.textPrimary)
                .centeredLinesWhenEnlarged()
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
    }
}

/// 테두리와 배경이 있는 버튼 라벨 모양
private struct CompleteOutlinedLabel: ViewModifier {
    let foreground: Color
    let background: Color

    func body(content: Content) -> some View {
        content
            .font(AppFont.bodyEmphasis)
            .foregroundStyle(foreground)
            .centeredLinesWhenEnlarged()
            .padding(AppSpacing.space8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(background, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
            .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: AppRadius.radius20)
    }
}
