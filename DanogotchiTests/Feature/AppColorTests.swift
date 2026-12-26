@testable import DesignSystem
import SwiftUI
import Testing

final class AppColorTests {
    /// 색 이름이나 번들이 틀리면 오류 없이 투명해진다
    @Test(arguments: [
        ("coral", AppColor.coral), ("sage", AppColor.sage), ("sky", AppColor.sky), ("lavender", AppColor.lavender),
        ("butter", AppColor.butter), ("ocean", AppColor.ocean), ("grass", AppColor.grass),
        ("white", AppColor.white), ("black", AppColor.black),
        ("gray15", AppColor.gray15), ("gray30", AppColor.gray30), ("gray45", AppColor.gray45),
        ("gray60", AppColor.gray60), ("gray75", AppColor.gray75), ("gray90", AppColor.gray90),
        ("background", AppColor.background), ("textPrimary", AppColor.textPrimary), ("textSecondary", AppColor.textSecondary),
        ("card", AppColor.card), ("surface", AppColor.surface), ("groupedBackground", AppColor.groupedBackground),
        ("outline", AppColor.outline), ("inverse", AppColor.inverse), ("onInverse", AppColor.onInverse),
        ("imagePlaceholder", AppColor.imagePlaceholder), ("primary", AppColor.primary), ("error", AppColor.error),
        ("appWhite", AppColor.appWhite), ("appGreen", AppColor.appGreen), ("appRed", AppColor.appRed)
    ])
    func tokenIsFoundInModuleBundle(name _: String, color: Color) {
        #expect(color.resolve(in: EnvironmentValues()).opacity == 1)
    }
}
