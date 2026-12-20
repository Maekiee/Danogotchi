import ComposableArchitecture
import SwiftUI

/// 최근 53주 학습 잔디 UI (열 = 주, 행 = 요일)
struct CalendarHeatmap: View {
    let store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar

    private static let weekCount = 53

    private var weeks: [[Date?]] {
        let cal = calendar.calendar
        guard let thisWeek = cal.dateInterval(of: .weekOfYear, for: calendar.now)?.start,
              let start = cal.date(byAdding: .weekOfYear, value: 1 - Self.weekCount, to: thisWeek) else { return [] }
        return (0..<Self.weekCount).map { week in
            (0..<7).map { weekday in
                cal.date(byAdding: .day, value: week * 7 + weekday, to: start)
                    .map { cal.startOfDay(for: $0) }
                    .flatMap { $0 <= calendar.now ? $0 : nil }
            }
        }
    }

    var body: some View {
        let weeks = weeks
        let selected = store.selectedDate
        let cal = calendar.calendar
        let symbols = CalendarStyle.weekdaySymbols(cal)
        let monthFormatter = CalendarStyle.formatter("MMM", calendar: cal)
        let firsts = weeks.enumerated().compactMap { column, week -> (column: Int, date: Date)? in
            week.compactMap(\.self).first { cal.component(.day, from: $0) == 1 }.map { (column, $0) }
        }
        HStack(alignment: .top, spacing: AppSpacing.space4) {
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
            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: AppSpacing.space4) {
                    ZStack(alignment: .topLeading) {
                        ForEach(firsts, id: \.date) { first in
                            Text(monthFormatter.string(from: first.date))
                                .fixedSize()
                                .padding(
                                    .leading,
                                    CGFloat(first.column) * (CalendarStyle.heatmapCell + CalendarStyle.heatmapGap)
                                )
                        }
                    }
                    .frame(height: CalendarStyle.heatmapCell, alignment: .topLeading)
                    .font(AppFont.scaled(.caption, relativeTo: .caption))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(AppColor.textSecondary)
                    HStack(spacing: CalendarStyle.heatmapGap) {
                        ForEach(weeks, id: \.self) { week in
                            VStack(spacing: CalendarStyle.heatmapGap) {
                                ForEach(0..<7, id: \.self) { row in
                                    let date = week[row]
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

    private func accessibilityValue(_ weeks: [[Date?]]) -> String {
        let days = weeks.joined().compactMap { $0.flatMap { calendar.days[$0] } }
        let top = days.max { ($0.words.count, $0.date) < ($1.words.count, $1.date) }
        guard let top else { return String(localized: "\(0)일 학습") }
        let date = CalendarStyle.date(top.date, calendar: calendar.calendar, template: "MMMd")
        return String(localized: "\(days.count)일 학습, 가장 많이 학습한 날 \(date) \(top.words.count)개")
    }
}
