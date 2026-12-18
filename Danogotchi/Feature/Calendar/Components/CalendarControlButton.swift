import SwiftUI

/// 캡슐 배경의 캘린더 조작 버튼
struct CalendarControlButton<Label: View>: View {
    let disabled: Bool
    let action: () -> Void
    @ContentBuilder let label: Label

    var body: some View {
        Button(action: action) {
            label.background(AppColor.gray45.opacity(0.12), in: Capsule())
        }
        .buttonStyle(CalendarControlStyle())
        .disabled(disabled)
    }
}
