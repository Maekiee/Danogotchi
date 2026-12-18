import SwiftUI

/// 잔디 왼쪽의 요일 글자, 한 줄 걸러 표시
struct CalendarHeatmapWeekdayLabels: View {
    let calendar: Calendar

    var body: some View {
        let symbols = CalendarStyle.weekdaySymbols(calendar)
        VStack(alignment: .leading, spacing: CalendarStyle.heatmapGap) {
            ForEach(0..<7, id: \.self) { row in
                Text(row % 2 == 1 && symbols.count == 7 ? symbols[row] : "")
                    .frame(height: CalendarStyle.heatmapCell)
            }
        }
        .font(AppFont.scaled(.caption, relativeTo: .caption))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .foregroundStyle(AppColor.textSecondary)
        .frame(minWidth: 16, alignment: .leading)
        .padding(.top, CalendarStyle.heatmapCell + AppSpacing.space4)
    }
}
