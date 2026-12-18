import ComposableArchitecture
import SwiftUI

struct CalendarView: View {
    let store: StoreOf<CalendarFeature>
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.space16) {
                if let calendar = store.calendar,
                   let month = store.displayedMonth {
                    CalendarCard {
                        CalendarHeatmap(calendar: calendar, selected: store.selectedDate) {
                            store.send(.heatmapTapped($0))
                        }
                    }
                    
                    CalendarChips(calendar: calendar)
                    
                    CalendarCard {
                        CalendarMonthGrid(
                            calendar: calendar,
                            month: month,
                            selected: store.selectedDate,
                            onMonthChange: { store.send(.monthPicked($0)) },
                            onSelect: { store.send(.dateTapped($0)) }
                        )
                        
                        CalendarControls(store: store, calendar: calendar, month: month)
                    }
                    
                    if store.loadStatus == .failed {
                        CalendarStateCard(kind: .failed) { store.send(.refresh) }
                    }
                    
                    CalendarDayRecords(store: store, calendar: calendar, month: month)
                } else if store.loadStatus == .failed {
                    CalendarStateCard(kind: .failed) { store.send(.refresh) }
                } else {
                    CalendarStateCard(kind: .loading)
                }
            }
            .padding(AppSpacing.space20)
        }
        .background(AppColor.background.ignoresSafeArea())
        .foregroundStyle(AppColor.textPrimary)
        .font(AppFont.scaled(.body))
        .navigationTitle("캘린더")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { store.send(.closeButtonTapped) } label: {
                    Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("캘린더 닫기")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { store.send(.statsButtonTapped) } label: {
                    HStack(spacing: 3) {
                        Text("학습 통계")
                        Image(systemName: "chevron.right")
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityLabel("학습 통계")
                .accessibilityIdentifier("calendar.stats")
            }
        }
        .task { store.send(.appeared) }
        .onAppear { CrashReporter.screenDidAppear("CalendarView") }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.refresh) }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange))
                .receive(on: DispatchQueue.main)
        ) { _ in
            store.send(.refresh)
        }
    }
}

#Preview {
    NavigationStack {
        CalendarView(store: Store(initialState: CalendarFeature.State()) {
            CalendarFeature()
        } withDependencies: {
            $0.calendarClient.fetch = { StudyCalendar(histories: [], now: Date(), calendar: .current) }
            $0.calendarClient.reportError = { _ in }
        })
    }
}
