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
            outlined(configuration.label, foreground: AppColor.onInverse, background: AppColor.inverse)
        case .secondary:
            outlined(configuration.label, foreground: AppColor.textPrimary, background: AppColor.surface)
        case .text:
            configuration.label
                .font(AppFont.label)
                .foregroundStyle(AppColor.textPrimary)
                .centeredLinesAtAccessibilitySizes()
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private func outlined(_ label: Configuration.Label, foreground: Color, background: Color) -> some View {
        label
            .font(AppFont.bodyEmphasis)
            .foregroundStyle(foreground)
            .centeredLinesAtAccessibilitySizes()
            .padding(AppSpacing.space8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(background, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
            .roundedBorder(AppColor.outline, width: AppBorder.regular, radius: AppRadius.radius20)
    }
}
