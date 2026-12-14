import ComposableArchitecture
import Foundation

@Reducer
struct StudyStatsFeature {
    @ObservableState
    struct State: Equatable {
        enum LoadStatus: Equatable {
            case idle
            case loading(UUID)
            case failed
        }

        var stats: StudyStats?
        var loadStatus: LoadStatus = .idle
        var selectedTopic: String?
        var selectedPart: String?

        var isLoading: Bool {
            if case .loading = loadStatus { return true }
            return false
        }
    }

    enum Action: Equatable {
        case appeared
        case refresh
        case loaded(UUID, StudyStats)
        case loadFailed(UUID)
        case topicSelected(String?)
        case partSelected(String?)
        case wordsTapped
        case closeButtonTapped
        case disappeared
        case delegate(Delegate)

        enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.studyStatsClient) var client
    @Dependency(\.date.now) var now
    @Dependency(\.uuid) var uuid

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                guard !state.isLoading, state.stats == nil else { return .none }
                return load(&state)
            case .refresh:
                return load(&state)
            case let .loaded(id, stats):
                guard state.loadStatus == .loading(id) else { return .none }
                state.loadStatus = .idle
                state.stats = stats
                state.selectedTopic = nil
                state.selectedPart = nil
                return .none
            case let .loadFailed(id):
                guard state.loadStatus == .loading(id) else { return .none }
                state.loadStatus = .failed
                return .none
            case let .topicSelected(value):
                guard let value else { return .none }
                state.selectedTopic = value
                return .none
            case let .partSelected(value):
                guard let value else { return .none }
                state.selectedPart = value
                return .none
            case .wordsTapped:
                guard let stats = state.stats, state.loadStatus == .idle else { return .none }
                return .send(.delegate(.navigate(.words(stats.words))))
            case .closeButtonTapped:
                if state.isLoading { state.loadStatus = .idle }
                return .concatenate(.cancel(id: CancelID.load), .send(.delegate(.close)))
            case .disappeared:
                if state.isLoading { state.loadStatus = .idle }
                return .cancel(id: CancelID.load)
            case .delegate:
                return .none
            }
        }
    }

    private func load(_ state: inout State) -> Effect<Action> {
        let id = uuid()
        let date = now
        state.loadStatus = .loading(id)
        return .run { [client] send in
            do {
                let stats = try await client.fetch(date)
                try Task.checkCancellation()
                await send(.loaded(id, stats))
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
