import ComposableArchitecture
@testable import Domain
@testable import FeatureStudyStats
import Foundation
import Testing

@MainActor
final class CalendarFeatureTests {
    private let today = statsDate(2026, 9, 26, 0)
    private let september = statsDate(2026, 9, 1, 0)
    private let words = makeQuizWords(2)

    @Test func appearedLoadsCurrentMonthAndSelectsToday() async {
        let calendar = makeCalendar()
        let (calendars, continuation) = AsyncStream.makeStream(of: StudyCalendar.self)
        let store = makeStore {
            $0.fetch = {
                for await calendar in calendars { return calendar }
                throw CancellationError()
            }
        }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.appeared)
        continuation.yield(calendar)
        await store.receive(\.calendarResponse.success) {
            $0.loadStatus = .idle
            $0.calendar = calendar
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
        await store.send(.appeared)
        await store.finish()
    }

    @Test func monthPickerOpensAndPickingMonthClosesIt() async {
        let store = makeStore(state: loadedState())
        await store.send(.monthButtonTapped) { $0.isPickingMonth = true }
        await store.send(.monthPickerCancelButtonTapped) { $0.isPickingMonth = false }
        await store.send(.monthButtonTapped) { $0.isPickingMonth = true }
        await store.send(.binding(.set(\.isPickingMonth, false))) { $0.isPickingMonth = false }
        await store.send(.monthButtonTapped) { $0.isPickingMonth = true }
        await store.send(.monthPicked(statsDate(2026, 8, 1, 0))) {
            $0.isPickingMonth = false
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.finish()
    }

    /// 페이지 스크롤은 다른 달일 때만 이동
    @Test func monthScrollMovesOnlyToDifferentMonth() async {
        let store = makeStore(state: loadedState())
        await store.send(.monthScrolled(nil))
        await store.send(.monthScrolled(september))
        await store.send(.monthScrolled(statsDate(2026, 8, 1, 0))) {
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.finish()
    }

    /// 범위는 2022년 1월(현재 연도 포함 5개 연도)~현재 달
    @Test func monthMovesStayInRangeAndClearSelection() async {
        let store = makeStore(state: loadedState())
        await store.send(.monthMoveButtonTapped(1))
        await store.send(.monthMoveButtonTapped(-1)) {
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.monthPicked(statsDate(2022, 1, 1, 0))) { $0.displayedMonth = statsDate(2022, 1, 1, 0) }
        await store.send(.monthMoveButtonTapped(-1))
        await store.send(.monthPicked(statsDate(2021, 12, 1, 0)))
        await store.send(.monthPicked(statsDate(2026, 10, 1, 0)))
        await store.send(.monthPicked(statsDate(2026, 9, 15))) { $0.displayedMonth = self.september }
        await store.finish()
    }

    @Test func emptyRecordsStillMoveToPastMonths() async {
        let empty = StudyCalendar(histories: [], now: statsDate(), calendar: statsCalendar())
        let store = makeStore(state: CalendarFeature.State(calendar: empty, displayedMonth: september, selectedDate: today))
        await store.send(.monthMoveButtonTapped(-1)) {
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.todayButtonTapped) {
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
        await store.finish()
    }

    @Test func heatmapTapMovesMonthAndIgnoresFuture() async {
        let store = makeStore(state: loadedState())
        await store.send(.heatmapTapped(statsDate(2026, 7, 10, 14))) {
            $0.selectedDate = statsDate(2026, 7, 10, 0)
            $0.displayedMonth = statsDate(2026, 7, 1, 0)
        }
        await store.send(.heatmapTapped(statsDate(2026, 9, 27, 0)))
        await store.send(.heatmapTapped(statsDate(2026, 6, 30))) {
            $0.selectedDate = statsDate(2026, 6, 30, 0)
            $0.displayedMonth = statsDate(2026, 6, 1, 0)
        }
        await store.finish()
    }

    @Test func dateTapIgnoresFutureAndTodayReturnsToCurrentMonth() async {
        let store = makeStore(state: loadedState())
        await store.send(.dateTapped(statsDate(2026, 9, 27, 0)))
        await store.send(.dateTapped(statsDate(2026, 9, 24))) { $0.selectedDate = statsDate(2026, 9, 24, 0) }
        await store.send(.monthMoveButtonTapped(-2)) {
            $0.displayedMonth = statsDate(2026, 7, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.todayButtonTapped) {
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
        await store.finish()
    }

    @Test func dayChangeMovesTodaySelectionButKeepsOtherDates() async {
        let tomorrow = makeCalendar(now: statsDate(2026, 10, 1))
        let store = makeStore(state: loadedState()) { $0.fetch = { tomorrow } }
        await store.send(.refresh) { $0.loadStatus = .loading }
        await store.receive(\.calendarResponse.success) {
            $0.loadStatus = .idle
            $0.calendar = tomorrow
            $0.displayedMonth = statsDate(2026, 10, 1, 0)
            $0.selectedDate = statsDate(2026, 10, 1, 0)
        }

        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let other = makeStore(state: state) { $0.fetch = { tomorrow } }
        await other.send(.refresh) { $0.loadStatus = .loading }
        await other.receive(\.calendarResponse.success) {
            $0.loadStatus = .idle
            $0.calendar = tomorrow
        }
        await store.finish()
        await other.finish()
    }

    /// 날짜 키가 새 시간대 자정이라 보던 날짜·달도 같은 날의 새 시간대 자정으로 옮긴다
    @Test func timeZoneChangeKeepsViewedDayInNewTimeZone() async {
        let utc = statsCalendar("UTC")
        let moved = StudyCalendar(histories: [], now: statsDate(), calendar: utc)
        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let store = makeStore(state: state) { $0.fetch = { moved } }
        await store.send(.refresh) { $0.loadStatus = .loading }
        await store.receive(\.calendarResponse.success) {
            $0.loadStatus = .idle
            $0.calendar = moved
            $0.selectedDate = statsDate(2026, 9, 24, 0, calendar: utc)
            $0.displayedMonth = statsDate(2026, 9, 1, 0, calendar: utc)
        }
        await store.finish()
    }

    @Test func refreshFailureKeepsExistingCalendar() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: loadedState()) {
            $0.fetch = { throw CocoaError(.fileReadUnknown) }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.refresh) { $0.loadStatus = .loading }
        await store.receive(\.calendarResponse.failure) { $0.loadStatus = .failed }
        #expect(store.state.calendar != nil)
        #expect(reportCount.value == 1)
        await store.finish()
    }

    @Test func disappearedCancelsLoadingAndStatsButtonWorksWhileLoading() async {
        let store = makeStore { $0.fetch = { try await Task.never() } }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.statsButtonTapped)
        await store.receive(\.delegate.navigate, .stats)
        await store.send(.disappeared) { $0.loadStatus = .idle }
        await store.finish()
        #expect(store.state.calendar == nil)
    }

    @Test func emptyDayTextTellsTodayFromOtherDays() {
        var state = loadedState()
        #expect(state.emptyDayText == String(localized: "오늘은 아직 학습 기록이 없어요"))
        state.selectedDate = statsDate(2026, 9, 25, 0)
        #expect(state.emptyDayText == String(localized: "이날은 학습 기록이 없어요"))
    }

    @Test func wordTappedOpensDailyDetailOfSelectedDate() async throws {
        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let store = makeStore(state: state)
        let word = try #require(state.calendar?.days[statsDate(2026, 9, 24, 0)]?.words.first)
        await store.send(.wordTapped(UUID()))
        await store.send(.wordTapped(word.id))
        await store.receive(\.delegate.navigate, .word(word, isDaily: true))
        await store.finish()
    }

    @Test func closeButtonSendsCloseAndCancelsLoading() async {
        let store = makeStore { $0.fetch = { try await Task.never() } }
        await store.send(.appeared) { $0.loadStatus = .loading }
        await store.send(.closeButtonTapped) { $0.loadStatus = .idle }
        await store.receive(\.delegate.close)
        await store.finish()
    }

    /// 첫 기록 7월, 9월 24일 기록, 기준 시각 9월 26일 12시
    private func makeCalendar(now: Date = statsDate()) -> StudyCalendar {
        let rows = [makeQuizAnswer(words[0], createAt: statsDate(2026, 7, 10)).history,
                    makeQuizAnswer(words[1], isCorrect: false, createAt: statsDate(2026, 9, 24)).history]
        return StudyCalendar(histories: rows, now: now, calendar: statsCalendar())
    }

    private func loadedState() -> CalendarFeature.State {
        CalendarFeature.State(calendar: makeCalendar(), displayedMonth: september, selectedDate: today)
    }

    private func makeStore(
        state: CalendarFeature.State = CalendarFeature.State(), _ update: (inout CalendarClient) -> Void = { _ in }
    ) -> TestStoreOf<CalendarFeature> {
        TestStore(initialState: state) {
            CalendarFeature()
        } withDependencies: {
            update(&$0.calendarClient)
        }
    }
}
