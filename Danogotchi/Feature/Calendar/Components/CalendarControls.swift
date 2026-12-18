import ComposableArchitecture
import SwiftUI

/// 월 메뉴 · 오늘 · ‹ ›, 접근성 글자 크기에서는 두 줄
struct CalendarControls: View {
    let store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar
    let month: Date
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPickingMonth = false

    var body: some View {
        let isToday = month == calendar.currentMonth && store.selectedDate == calendar.today
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppSpacing.space8))
            : AnyLayout(HStackLayout(spacing: AppSpacing.space8))
        layout {
            Button { isPickingMonth = true } label: {
                HStack(spacing: AppSpacing.space4) {
                    Text(CalendarStyle.date(month, calendar: calendar.calendar, template: "yMMM"))
                        .font(AppFont.scaled(.bodyEmphasis))
                        .monospacedDigit()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColor.textSecondary)
                }
                .padding(.horizontal, AppSpacing.space12)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(AppColor.gray45.opacity(0.12), in: Capsule())
            }
            .buttonStyle(CalendarControlStyle())
            .accessibilityIdentifier("calendar.month")
            .sheet(isPresented: $isPickingMonth) {
                CalendarMonthPickerSheet(calendar: calendar, month: month, onSelect: { picked in
                    store.send(.monthPicked(picked))
                    isPickingMonth = false
                }, onCancel: { isPickingMonth = false })
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            HStack(spacing: AppSpacing.space8) {
                CalendarControlButton(disabled: isToday) { store.send(.todayTapped) } label: {
                    Text("오늘")
                        .font(AppFont.scaled(.label, relativeTo: .subheadline))
                        .padding(.horizontal, AppSpacing.space12)
                        .frame(minHeight: 44)
                }
                CalendarControlButton(disabled: month <= calendar.oldestMonth) { slideMonth(-1) } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("이전 달")
                CalendarControlButton(disabled: month >= calendar.currentMonth) { slideMonth(1) } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("다음 달")
            }
        }
    }

    /// 이전·다음 달로 페이지 이동, 동작 줄이기면 애니메이션 없음
    private func slideMonth(_ offset: Int) {
        store.send(.monthMoved(offset), animation: reduceMotion ? nil : .easeInOut(duration: 0.25))
    }
}
