import ComposableArchitecture
import Foundation

@Reducer
struct CalendarFeature {
    @ObservableState
    struct State: Equatable {
        enum LoadStatus: Equatable {
            case idle
            case loading(UUID)
            case failed
        }

        var calendar: StudyCalendar?
        var displayedMonth: Date?
        var selectedDate: Date?
        var loadStatus: LoadStatus = .idle
        var isPickingMonth = false

        var isLoading: Bool {
            if case .loading = loadStatus { return true }
            return false
        }
    }

    enum Action: Equatable {
        case appeared
        case refresh
        case loaded(UUID, StudyCalendar)
        case loadFailed(UUID)
        case disappeared
        case monthMoved(Int)
        case monthPicked(Date)
        case monthScrolled(Date?)
        case monthPickerPresented(Bool)
        case todayTapped
        case dateTapped(Date)
        case heatmapTapped(Date)
        case wordTapped(UUID)
        case statsButtonTapped
        case closeButtonTapped
        case delegate(Delegate)

        enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.calendarClient) var client
    @Dependency(\.uuid) var uuid

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                guard !state.isLoading, state.calendar == nil else { return .none }
                return load(&state)
            case .refresh:
                return load(&state)
            case let .loaded(id, calendar):
                guard state.loadStatus == .loading(id) else { return .none }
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
            case let .loadFailed(id):
                guard state.loadStatus == .loading(id) else { return .none }
                state.loadStatus = .failed
                return .none
            case .disappeared:
                if state.isLoading { state.loadStatus = .idle }
                return .cancel(id: CancelID.load)
            case let .monthMoved(offset):
                guard let calendar = state.calendar, let month = state.displayedMonth,
                      let target = calendar.calendar.date(byAdding: .month, value: offset, to: month) else { return .none }
                show(month: target, in: &state)
                return .none
            case let .monthPicked(month):
                state.isPickingMonth = false
                show(month: month, in: &state)
                return .none
            case let .monthScrolled(page):
                guard let page, page != state.displayedMonth else { return .none }
                show(month: page, in: &state)
                return .none
            case let .monthPickerPresented(isPresented):
                state.isPickingMonth = isPresented
                return .none
            case .todayTapped:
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
                if state.isLoading { state.loadStatus = .idle }
                return .concatenate(.cancel(id: CancelID.load), .send(.delegate(.close)))
            case .delegate:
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
        let id = uuid()
        state.loadStatus = .loading(id)
        return .run { [client] send in
            do {
                let result = try await client.fetch()
                try Task.checkCancellation()
                await send(.loaded(id, result))
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                client.reportError(error)
                await send(.loadFailed(id))
            }
        }
        .cancellable(id: CancelID.load, cancelInFlight: true)
    }
}
