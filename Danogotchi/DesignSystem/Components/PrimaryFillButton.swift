import SwiftUI

/// 화면의 주 동작 버튼. 가로를 채우고 높이는 48부터 시작한다
struct PrimaryFillButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(PrimaryFillButtonStyle())
    }
}

private struct PrimaryFillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.title3)
            // 비활성 색은 UIKit filled 버튼이 실제로 그리던 시스템 색
            .foregroundStyle(isEnabled ? AnyShapeStyle(AppColor.onInverse) : AnyShapeStyle(Color.primary.tertiary))
            .centeredLinesAtAccessibilitySizes()
            .padding(AppSpacing.space8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                isEnabled ? AnyShapeStyle(AppColor.inverse) : AnyShapeStyle(.fill.tertiary),
                in: RoundedRectangle(cornerRadius: AppRadius.radius20)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

#if DEBUG
    #Preview("PrimaryFillButton") {
        VStack(spacing: AppSpacing.space16) {
            PrimaryFillButton(title: "다음") {}
            PrimaryFillButton(title: "다음") {}
                .disabled(true)
        }
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
