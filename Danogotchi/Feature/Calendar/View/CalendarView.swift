import ComposableArchitecture
import SwiftUI

struct CalendarView: View {
    @Bindable var store: StoreOf<CalendarFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.space16) {
                if let calendar = store.calendar,
                   let month = store.displayedMonth {
                    SectionContainer {
                        CalendarHeatmap(store: store, calendar: calendar)
                    }

                    let chipLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.space8))
                        : AnyLayout(HStackLayout(spacing: AppSpacing.space8))
                    chipLayout {
                        CalendarChip(systemImage: "flame", text: String(localized: "\(calendar.streak)일 연속"),
                                     accessibilityText: String(localized: "연속 학습 \(calendar.streak)일"))
                        CalendarChip(systemImage: "calendar",
                                     text: String(localized: "총 \(calendar.studiedDayCount)일 학습"),
                                     accessibilityText: String(localized: "총 학습일 \(calendar.studiedDayCount)일"))
                    }

                    SectionContainer {
                        CalendarMonthGrid(store: store, calendar: calendar, month: month)

                        let isToday = month == calendar.currentMonth && store.selectedDate == calendar.today
                        let controlLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(spacing: AppSpacing.space8))
                            : AnyLayout(HStackLayout(spacing: AppSpacing.space8))
                        controlLayout {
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

                    if store.loadStatus == .failed {
                        CalendarStateCard(kind: .failed) { store.send(.refresh) }
                    }

                    if calendar.days.isEmpty {
                        CalendarStateCard(kind: .empty)
                    } else if let date = store.selectedDate {
                        if let day = calendar.days[date] {
                            let accuracy = CalendarStyle.percentValue(day.correctCount, day.answerCount)
                            CalendarHeading(
                                title: CalendarStyle.date(date, calendar: calendar.calendar, template: "MMMdE"),
                                subtitle: String(
                                    localized: "단어 \(day.words.count)개 · 정답률 \(accuracy)% · 퀴즈 \(day.quizCount)회"
                                )
                            )
                            ForEach(day.words) { word in
                                Button { store.send(.wordTapped(word.id)) } label: { CalendarWordCard(word: word) }
                                    .buttonStyle(.plain)
                                    .accessibilityElement(children: .combine)
                            }
                        } else {
                            CalendarSelection(text: date == calendar.today
                                ? String(localized: "오늘은 아직 학습 기록이 없어요")
                                : String(localized: "이날은 학습 기록이 없어요"))
                        }
                    } else if !calendar.hasRecords(inMonth: month) {
                        CalendarSelection(text: String(localized: "이 달에는 학습 기록이 없어요"))
                    }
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
        .onSceneActive { store.send(.refresh) }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange))
                .receive(on: DispatchQueue.main)
        ) { _ in
            store.send(.refresh)
        }
    }

    /// 이전·다음 달로 페이지 이동, 동작 줄이기면 애니메이션 없음
    private func slideMonth(_ offset: Int) {
        store.send(.monthMoved(offset), animation: reduceMotion ? nil : .easeInOut(duration: 0.25))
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
