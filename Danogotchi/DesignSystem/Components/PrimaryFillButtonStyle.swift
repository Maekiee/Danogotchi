import SwiftUI

/// 화면의 주 동작 버튼 모양. 가로를 채우고 높이는 48부터 시작한다
public struct PrimaryFillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.title3)
            .foregroundStyle(isEnabled ? AnyShapeStyle(AppColor.onInverse) : AnyShapeStyle(AppColor.textPrimary.tertiary))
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
    public static var primaryFill: Self { PrimaryFillButtonStyle() }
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
