import ComposableArchitecture
import Domain
import Foundation
import OSLog
import Util

@Reducer
public struct CalendarFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum LoadStatus: Equatable {
            case idle
            case loading
            case failed
        }

        var calendar: StudyCalendar?
        var displayedMonth: Date?
        var selectedDate: Date?
        var loadStatus: LoadStatus = .idle
        var isPickingMonth = false

        var emptyDayText: String {
            selectedDate == calendar?.today
                ? String(localized: "오늘은 아직 학습 기록이 없어요")
                : String(localized: "이날은 학습 기록이 없어요")
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case appeared
        case refresh
        case calendarResponse(Result<StudyCalendar, Error>)
        case disappeared
        case monthButtonTapped
        case monthPickerCancelButtonTapped
        case monthPicked(Date)
        case monthMoveButtonTapped(Int)
        case monthScrolled(Date?)
        case todayButtonTapped
        case dateTapped(Date)
        case heatmapTapped(Date)
        case wordTapped(UUID)
        case statsButtonTapped
        case closeButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.calendarClient) var client

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .appeared:
                guard state.loadStatus != .loading, state.calendar == nil else { return .none }
                return load(&state)

            case .refresh:
                return load(&state)

            case let .calendarResponse(.success(calendar)):
                state.loadStatus = .idle
                if state.calendar == nil || state.selectedDate == state.calendar?.today {
                    state.displayedMonth = calendar.currentMonth
                    state.selectedDate = calendar.today
                } else if let old = state.calendar?.calendar, old.timeZone != calendar.calendar.timeZone {
                    state.selectedDate = state.selectedDate.flatMap {
                        calendar.calendar.date(from: old.dateComponents([.year, .month, .day], from: $0))
                    }
                    state.displayedMonth = state.displayedMonth.flatMap {
                        calendar.calendar.date(from: old.dateComponents([.year, .month], from: $0))
                    }
                }
                state.calendar = calendar
                return .none

            case let .calendarResponse(.failure(error)):
                AppLogger.database.failure("캘린더 조회 실패", error)
                client.reportError(error)
                state.loadStatus = .failed
                return .none

            case .disappeared:
                return cancelLoad(&state)

            case .monthButtonTapped:
                state.isPickingMonth = true
                return .none

            case .monthPickerCancelButtonTapped:
                state.isPickingMonth = false
                return .none

            case let .monthPicked(month):
                state.isPickingMonth = false
                show(month: month, in: &state)
                return .none

            case let .monthMoveButtonTapped(offset):
                guard let calendar = state.calendar, let month = state.displayedMonth,
                      let target = calendar.calendar.date(byAdding: .month, value: offset, to: month) else { return .none }
                show(month: target, in: &state)
                return .none

            case let .monthScrolled(page):
                guard let page, page != state.displayedMonth else { return .none }
                show(month: page, in: &state)
                return .none

            case .todayButtonTapped:
                guard let calendar = state.calendar else { return .none }
                state.displayedMonth = calendar.currentMonth
                state.selectedDate = calendar.today
                return .none

            case let .dateTapped(date), let .heatmapTapped(date):
                guard let calendar = state.calendar, date <= calendar.now else { return .none }
                state.selectedDate = calendar.calendar.startOfDay(for: date)
                if case .heatmapTapped = action { state.displayedMonth = calendar.month(of: date) }
                return .none

            case let .wordTapped(id):
                guard let date = state.selectedDate,
                      let word = state.calendar?.days[date]?.words.first(where: { $0.id == id }) else { return .none }
                return .send(.delegate(.navigate(.word(word, isDaily: true))))

            case .statsButtonTapped:
                return .send(.delegate(.navigate(.stats)))

            case .closeButtonTapped:
                return .merge(cancelLoad(&state), .send(.delegate(.close)))

            case .binding, .delegate:
                return .none
            }
        }
    }

    /// 최근 5개 연도~현재 달 안에서 이동, 이동 시 선택 해제
    private func show(month: Date, in state: inout State) {
        guard let calendar = state.calendar else { return }
        let month = calendar.month(of: month)
        guard month >= calendar.oldestMonth, month <= calendar.currentMonth else { return }
        state.displayedMonth = month
        state.selectedDate = nil
    }

    private func load(_ state: inout State) -> Effect<Action> {
        state.loadStatus = .loading
        return .run { [client] send in
            await send(.calendarResponse(Result { try await client.fetch() }))
        }
        .cancellable(id: CancelID.load, cancelInFlight: true)
    }

    private func cancelLoad(_ state: inout State) -> Effect<Action> {
        if state.loadStatus == .loading { state.loadStatus = .idle }
        return .cancel(id: CancelID.load)
    }
}
