import DesignSystem
import SwiftUI

/// 아이콘과 제목을 이어 붙인 메뉴 이름
struct SettingMenuTitle: View {
    let icon: String
    let title: String

    var body: some View {
        Text(verbatim: "\(icon)   \(title)")
            .foregroundStyle(AppColor.textPrimary)
    }
}
