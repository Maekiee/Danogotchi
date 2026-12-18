import ComposableArchitecture
import SwiftUI

/// 월 메뉴 · 오늘 · ‹ ›, 접근성 글자 크기에서는 두 줄
struct CalendarControls: View {
    @Bindable var store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar
    let month: Date
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isToday = month == calendar.currentMonth && store.selectedDate == calendar.today
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AppSpacing.space8))
            : AnyLayout(HStackLayout(spacing: AppSpacing.space8))
        layout {
            Button { store.send(.monthPickerPresented(true)) } label: {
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
            }
            .accessibilityIdentifier("calendar.month")
            HStack(spacing: AppSpacing.space8) {
                Button { store.send(.todayTapped) } label: {
                    Text("오늘")
                        .font(AppFont.scaled(.label, relativeTo: .subheadline))
                        .padding(.horizontal, AppSpacing.space12)
                        .frame(minHeight: 44)
                }
                .disabled(isToday)
                Button { slideMonth(-1) } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .disabled(month <= calendar.oldestMonth)
                .accessibilityLabel("이전 달")
                Button { slideMonth(1) } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .disabled(month >= calendar.currentMonth)
                .accessibilityLabel("다음 달")
            }
        }
        .buttonStyle(CalendarControlStyle())
        // 시트 안 버튼이 조작 버튼 스타일을 물려받지 않게 buttonStyle 뒤에 둠
        .sheet(isPresented: $store.isPickingMonth.sending(\.monthPickerPresented)) {
            CalendarMonthPickerSheet(
                calendar: calendar,
                month: month,
                onSelect: { store.send(.monthPicked($0)) },
                onCancel: { store.send(.monthPickerPresented(false)) }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    /// 이전·다음 달로 페이지 이동, 동작 줄이기면 애니메이션 없음
    private func slideMonth(_ offset: Int) {
        store.send(.monthMoved(offset), animation: reduceMotion ? nil : .easeInOut(duration: 0.25))
    }
}
