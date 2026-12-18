import ComposableArchitecture
import SwiftUI

/// 요일 머리글과 달마다 한 페이지인 6행 달력 UI
struct CalendarMonthGrid: View {
    @Bindable var store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar
    let month: Date

    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: AppSpacing.space4), count: 7) }

    private var pages: [Date] {
        var result: [Date] = []
        var page = calendar.oldestMonth
        while page <= calendar.currentMonth {
            result.append(page)
            guard let next = calendar.calendar.date(byAdding: .month, value: 1, to: page), next > page else { break }
            page = next
        }
        return result
    }

    /// 첫 주 시작일부터 42일, 앞뒤는 이웃 달
    private func dates(in page: Date) -> [Date] {
        let cal = calendar.calendar
        let offset = (cal.component(.weekday, from: page) - cal.firstWeekday + 7) % 7
        return (0..<42).compactMap { index in
            cal.date(byAdding: .day, value: index - offset, to: page).map { cal.startOfDay(for: $0) }
        }
    }

    var body: some View {
        let formatter = CalendarStyle.formatter("MMMMdEEEE", calendar: calendar.calendar)
        let selected = store.selectedDate
        VStack(spacing: AppSpacing.space8) {
            LazyVGrid(columns: columns, spacing: AppSpacing.space4) {
                ForEach(CalendarStyle.weekdaySymbols(calendar.calendar), id: \.self) { symbol in
                    Text(symbol)
                        .font(AppFont.scaled(.label, relativeTo: .subheadline))
                        .foregroundStyle(AppColor.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(minHeight: 20)
                        .accessibilityHidden(true)
                }
            }
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages, id: \.self) { page in
                        LazyVGrid(columns: columns, spacing: AppSpacing.space4) {
                            ForEach(dates(in: page), id: \.self) { date in
                                let isAdjacent = calendar.month(of: date) != page
                                let isFuture = date > calendar.now
                                let day = calendar.days[date]
                                CalendarMonthDayCell(
                                    store: store,
                                    date: date,
                                    dayNumber: calendar.calendar.component(.day, from: date),
                                    label: formatter.string(from: date),
                                    kind: isAdjacent ? .adjacent : isFuture ? .future : .selectable,
                                    level: isAdjacent || isFuture ? 0 : day?.level ?? 0,
                                    wordCount: day?.words.count,
                                    isSelected: !isAdjacent && date == selected,
                                    isToday: !isAdjacent && date == calendar.today
                                )
                            }
                        }
                        .containerRelativeFrame(.horizontal)
                        .accessibilityHidden(page != month)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .scrollPosition(id: $store.displayedMonth.sending(\.monthScrolled), anchor: .center)
        }
    }
}
