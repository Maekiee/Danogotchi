import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class CalendarFeatureTests {
    private let firstID = UUID(0)
    private let today = statsDate(2026, 9, 26, 0)
    private let september = statsDate(2026, 9, 1, 0)
    private let words = makeQuizWords(2)

    @Test func appearedLoadsCurrentMonthAndSelectsToday() async {
        let calendar = makeCalendar()
        let store = makeStore(fetch: { calendar })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loaded(firstID, calendar)) {
            $0.loadStatus = .idle
            $0.calendar = calendar
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
        // 이미 읽었으면 다시 들어와도 읽지 않는다
        await store.send(.appeared)
    }

    @Test func monthPickerOpensAndPickingMonthClosesIt() async {
        let store = makeStore(state: loadedState())
        await store.send(.monthPickerPresented(true)) { $0.isPickingMonth = true }
        await store.send(.monthPickerPresented(false)) { $0.isPickingMonth = false }
        await store.send(.monthPickerPresented(true)) { $0.isPickingMonth = true }
        await store.send(.monthPicked(statsDate(2026, 8, 1, 0))) {
            $0.isPickingMonth = false
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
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
    }

    /// 범위는 2022년 1월(현재 연도 포함 5개 연도)~현재 달
    @Test func monthMovesStayInRangeAndClearSelection() async {
        let store = makeStore(state: loadedState())
        await store.send(.monthMoved(1))
        await store.send(.monthMoved(-1)) {
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.monthPicked(statsDate(2022, 1, 1, 0))) { $0.displayedMonth = statsDate(2022, 1, 1, 0) }
        await store.send(.monthMoved(-1))
        await store.send(.monthPicked(statsDate(2021, 12, 1, 0)))
        await store.send(.monthPicked(statsDate(2026, 10, 1, 0)))
        await store.send(.monthPicked(statsDate(2026, 9, 15))) { $0.displayedMonth = self.september }
    }

    @Test func emptyRecordsStillMoveToPastMonths() async {
        let empty = StudyCalendar(histories: [], now: statsDate(), calendar: statsCalendar())
        let store = makeStore(state: CalendarFeature.State(calendar: empty, displayedMonth: september, selectedDate: today))
        await store.send(.monthMoved(-1)) {
            $0.displayedMonth = statsDate(2026, 8, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.todayTapped) {
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
    }

    @Test func heatmapTapMovesMonthAndIgnoresFuture() async {
        let store = makeStore(state: loadedState())
        await store.send(.heatmapTapped(statsDate(2026, 7, 10, 14))) {
            $0.selectedDate = statsDate(2026, 7, 10, 0)
            $0.displayedMonth = statsDate(2026, 7, 1, 0)
        }
        await store.send(.heatmapTapped(statsDate(2026, 9, 27, 0)))
        // 첫 기록 달 이전 칸도 이동
        await store.send(.heatmapTapped(statsDate(2026, 6, 30))) {
            $0.selectedDate = statsDate(2026, 6, 30, 0)
            $0.displayedMonth = statsDate(2026, 6, 1, 0)
        }
    }

    @Test func dateTapIgnoresFutureAndTodayReturnsToCurrentMonth() async {
        let store = makeStore(state: loadedState())
        await store.send(.dateTapped(statsDate(2026, 9, 27, 0)))
        await store.send(.dateTapped(statsDate(2026, 9, 24))) { $0.selectedDate = statsDate(2026, 9, 24, 0) }
        await store.send(.monthMoved(-2)) {
            $0.displayedMonth = statsDate(2026, 7, 1, 0)
            $0.selectedDate = nil
        }
        await store.send(.todayTapped) {
            $0.displayedMonth = self.september
            $0.selectedDate = self.today
        }
    }

    @Test func dayChangeMovesTodaySelectionButKeepsOtherDates() async {
        let tomorrow = makeCalendar(now: statsDate(2026, 10, 1))
        let store = makeStore(state: loadedState(), fetch: { tomorrow })
        await store.send(.refresh) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loaded(firstID, tomorrow)) {
            $0.loadStatus = .idle
            $0.calendar = tomorrow
            $0.displayedMonth = statsDate(2026, 10, 1, 0)
            $0.selectedDate = statsDate(2026, 10, 1, 0)
        }

        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let other = makeStore(state: state, fetch: { tomorrow })
        await other.send(.refresh) { $0.loadStatus = .loading(self.firstID) }
        await other.receive(.loaded(firstID, tomorrow)) {
            $0.loadStatus = .idle
            $0.calendar = tomorrow
        }
    }

    /// 날짜 키가 새 시간대 자정이라 보던 날짜·달도 같은 날의 새 시간대 자정으로 옮긴다
    @Test func timeZoneChangeKeepsViewedDayInNewTimeZone() async {
        let utc = statsCalendar("UTC")
        let moved = StudyCalendar(histories: [], now: statsDate(), calendar: utc)
        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let store = makeStore(state: state, fetch: { moved })
        await store.send(.refresh) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loaded(firstID, moved)) {
            $0.loadStatus = .idle
            $0.calendar = moved
            $0.selectedDate = statsDate(2026, 9, 24, 0, calendar: utc)
            $0.displayedMonth = statsDate(2026, 9, 1, 0, calendar: utc)
        }
    }

    @Test func refreshFailureKeepsExistingCalendar() async {
        let errors = LockIsolated(0)
        let store = makeStore(state: loadedState(), fetch: { throw CocoaError(.fileReadUnknown) },
                              reportError: { _ in errors.withValue { $0 += 1 } })
        await store.send(.refresh) { $0.loadStatus = .loading(self.firstID) }
        await store.receive(.loadFailed(firstID)) { $0.loadStatus = .failed }
        #expect(store.state.calendar != nil)
        #expect(errors.value == 1)
    }

    @Test func disappearedCancelsLoadingAndStatsButtonWorksWhileLoading() async {
        let calendar = makeCalendar()
        let errors = LockIsolated(0)
        let store = makeStore(fetch: {
            try await Task.sleep(for: .seconds(3600))
            return calendar
        }, reportError: { _ in errors.withValue { $0 += 1 } })
        await store.send(.appeared) { $0.loadStatus = .loading(self.firstID) }
        await store.send(.statsButtonTapped)
        await store.receive(.delegate(.navigate(.stats)))
        await store.send(.disappeared) { $0.loadStatus = .idle }
        await store.finish()
        #expect(errors.value == 0)
        #expect(store.state.calendar == nil)
    }

    @Test func wordTappedOpensDailyDetailOfSelectedDate() async throws {
        var state = loadedState()
        state.selectedDate = statsDate(2026, 9, 24, 0)
        let store = makeStore(state: state)
        let word = try #require(state.calendar?.days[statsDate(2026, 9, 24, 0)]?.words.first)
        await store.send(.wordTapped(UUID()))
        await store.send(.wordTapped(word.id))
        await store.receive(.delegate(.navigate(.word(word, isDaily: true))))
    }

    @Test func closeButtonSendsCloseWithoutNavigating() async {
        let store = makeStore()
        await store.send(.closeButtonTapped)
        await store.receive(.delegate(.close))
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
        state: CalendarFeature.State = CalendarFeature.State(),
        fetch: @escaping @Sendable () async throws -> StudyCalendar = { throw CancellationError() },
        reportError: @escaping @Sendable (Error) -> Void = { _ in }
    ) -> TestStoreOf<CalendarFeature> {
        TestStore(initialState: state) {
            CalendarFeature()
        } withDependencies: {
            $0.calendarClient = CalendarClient(fetch: fetch, reportError: reportError)
            $0.uuid = .incrementing
        }
    }
}
