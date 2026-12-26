@testable import DesignSystem
import SwiftUI
import Testing

final class AppColorTests {
    /// 색 이름이나 번들이 틀리면 오류 없이 투명해진다
    @Test(arguments: [
        AppColor.coral, AppColor.sage, AppColor.sky, AppColor.lavender,
        AppColor.butter, AppColor.ocean, AppColor.grass,
        AppColor.white, AppColor.black,
        AppColor.gray15, AppColor.gray30, AppColor.gray45,
        AppColor.gray60, AppColor.gray75, AppColor.gray90,
        AppColor.background, AppColor.textPrimary, AppColor.textSecondary,
        AppColor.card, AppColor.surface, AppColor.groupedBackground,
        AppColor.outline, AppColor.inverse, AppColor.onInverse,
        AppColor.imagePlaceholder, AppColor.primary, AppColor.error,
        AppColor.appWhite, AppColor.appGreen, AppColor.appRed
    ])
    func tokenIsFoundInModuleBundle(color: Color) {
        #expect(color.resolve(in: EnvironmentValues()).opacity == 1)
    }
}
