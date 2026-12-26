import ComposableArchitecture
import DesignSystem
import SwiftUI

/// 잔디 한 칸, 미래 날짜는 빈 칸
struct CalendarHeatmapCell: View {
    let store: StoreOf<CalendarFeature>
    let date: Date?
    let level: Int

    var body: some View {
        if let date {
            let isSelected = store.selectedDate == date
            RoundedRectangle(cornerRadius: 3)
                .fill(level == 0 ? AppColor.gray45.opacity(0.15) : CalendarStyle.levelColor(level))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(AppColor.textPrimary, lineWidth: AppBorder.regular)
                    }
                }
                .frame(width: CalendarStyle.heatmapCell, height: CalendarStyle.heatmapCell)
                .contentShape(Rectangle().inset(by: -CalendarStyle.heatmapGap / 2))
                .onTapGesture { store.send(.heatmapTapped(date)) }
        } else {
            Color.clear.frame(width: CalendarStyle.heatmapCell, height: CalendarStyle.heatmapCell)
        }
    }
}
