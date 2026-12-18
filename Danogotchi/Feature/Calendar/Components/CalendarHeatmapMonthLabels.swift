import SwiftUI

/// 각 달 1일이 든 열 위에 월 표시
struct CalendarHeatmapMonthLabels: View {
    let weeks: [CalendarHeatmapWeek]
    let calendar: Calendar

    var body: some View {
        let formatter = CalendarStyle.formatter("MMM", calendar: calendar)
        let firsts = weeks.enumerated().compactMap { column, week -> (column: Int, date: Date)? in
            week.days.compactMap(\.self).first { calendar.component(.day, from: $0) == 1 }.map { (column, $0) }
        }
        ZStack(alignment: .topLeading) {
            ForEach(firsts, id: \.date) { first in
                Text(formatter.string(from: first.date))
                    .fixedSize()
                    .padding(.leading, CGFloat(first.column) * (CalendarStyle.heatmapCell + CalendarStyle.heatmapGap))
            }
        }
        .frame(height: CalendarStyle.heatmapCell, alignment: .topLeading)
        .font(AppFont.scaled(.caption, relativeTo: .caption))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .foregroundStyle(AppColor.textSecondary)
    }
}
