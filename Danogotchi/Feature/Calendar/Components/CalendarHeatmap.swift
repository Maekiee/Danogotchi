import ComposableArchitecture
import SwiftUI

/// 최근 53주 학습 잔디 UI (열 = 주, 행 = 요일)
struct CalendarHeatmap: View {
    let store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar

    private static let weekCount = 53

    private var weeks: [CalendarHeatmapWeek] {
        let cal = calendar.calendar
        guard let thisWeek = cal.dateInterval(of: .weekOfYear, for: calendar.now)?.start,
              let start = cal.date(byAdding: .weekOfYear, value: 1 - Self.weekCount, to: thisWeek) else { return [] }
        return (0..<Self.weekCount).compactMap { week in
            guard let first = cal.date(byAdding: .day, value: week * 7, to: start) else { return nil }
            return CalendarHeatmapWeek(id: first, days: (0..<7).map { weekday in
                cal.date(byAdding: .day, value: week * 7 + weekday, to: start)
                    .map { cal.startOfDay(for: $0) }
                    .flatMap { $0 <= calendar.now ? $0 : nil }
            })
        }
    }

    var body: some View {
        let weeks = weeks
        let selected = store.selectedDate
        HStack(alignment: .top, spacing: AppSpacing.space4) {
            CalendarHeatmapWeekdayLabels(calendar: calendar.calendar)
            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: AppSpacing.space4) {
                    CalendarHeatmapMonthLabels(weeks: weeks, calendar: calendar.calendar)
                    HStack(spacing: CalendarStyle.heatmapGap) {
                        ForEach(weeks) { week in
                            VStack(spacing: CalendarStyle.heatmapGap) {
                                ForEach(0..<7, id: \.self) { row in
                                    let date = week.days[row]
                                    CalendarHeatmapCell(
                                        store: store,
                                        date: date,
                                        level: date.flatMap { calendar.days[$0]?.level } ?? 0,
                                        isSelected: date != nil && date == selected
                                    )
                                }
                            }
                        }
                    }
                }
            }
            .defaultScrollAnchor(.trailing)
            .overlay(alignment: .leading) {
                LinearGradient(colors: [AppColor.card, AppColor.card.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 16)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("최근 1년 학습 기록")
        .accessibilityValue(accessibilityValue(weeks))
    }

    private func accessibilityValue(_ weeks: [CalendarHeatmapWeek]) -> String {
        let days = weeks.flatMap(\.days).compactMap { $0.flatMap { calendar.days[$0] } }
        let top = days.max { ($0.words.count, $0.date) < ($1.words.count, $1.date) }
        guard let top else { return String(localized: "\(0)일 학습") }
        let date = CalendarStyle.date(top.date, calendar: calendar.calendar, template: "MMMd")
        return String(localized: "\(days.count)일 학습, 가장 많이 학습한 날 \(date) \(top.words.count)개")
    }
}
