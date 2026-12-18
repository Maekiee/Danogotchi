import SwiftUI

/// 화면의 주 동작 버튼 모양. 가로를 채우고 높이는 48부터 시작한다
struct PrimaryFillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.title3)
            // 비활성 색은 UIKit filled 버튼이 실제로 그리던 시스템 색
            .foregroundStyle(isEnabled ? AnyShapeStyle(AppColor.onInverse) : AnyShapeStyle(Color.primary.tertiary))
            .centeredLinesWhenEnlarged()
            .padding(AppSpacing.space8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                isEnabled ? AnyShapeStyle(AppColor.inverse) : AnyShapeStyle(.fill.tertiary),
                in: RoundedRectangle(cornerRadius: AppRadius.radius20)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == PrimaryFillButtonStyle {
    static var primaryFill: Self { PrimaryFillButtonStyle() }
}

#if DEBUG
    #Preview("PrimaryFillButtonStyle") {
        VStack(spacing: AppSpacing.space16) {
            Button("다음") {}
            Button("다음") {}
                .disabled(true)
        }
        .buttonStyle(.primaryFill)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
