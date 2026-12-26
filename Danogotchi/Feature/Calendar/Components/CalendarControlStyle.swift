import DesignSystem
import SwiftUI

/// 캡슐 배경의 캘린더 조작 버튼 스타일, 비활성은 40% 투명도
struct CalendarControlStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(AppColor.gray45.opacity(0.12), in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }
}
