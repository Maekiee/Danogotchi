import SwiftUI

/// 연속 학습일 · 총 학습일 칩, 접근성 글자 크기에서는 세로 배치
struct CalendarChips: View {
    let streak: Int
    let studiedDayCount: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.space8))
            : AnyLayout(HStackLayout(spacing: AppSpacing.space8))
        layout {
            CalendarChip(systemImage: "flame", text: String(localized: "\(streak)일 연속"),
                         accessibilityText: String(localized: "연속 학습 \(streak)일"))
            CalendarChip(systemImage: "calendar", text: String(localized: "총 \(studiedDayCount)일 학습"),
                         accessibilityText: String(localized: "총 학습일 \(studiedDayCount)일"))
        }
    }
}
