import ComposableArchitecture
import Domain
import Foundation
import OSLog
import Util

@Reducer
public struct StudyStatsFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum LoadStatus: Equatable {
            case idle
            case loading
            case failed
        }

        var stats: StudyStats?
        var loadStatus: LoadStatus = .idle
        var selectedTopic: String?
        var selectedPart: String?
    }

    public enum Action {
        case appeared
        case refresh
        case statsResponse(Result<StudyStats, Error>)
        case topicSelected(String)
        case partSelected(String)
        case wordsButtonTapped
        case closeButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case close
            case navigate(StudyStatsDestination)
        }
    }

    private enum CancelID { case load }

    @Dependency(\.studyStatsClient) var client

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .appeared:
                guard state.loadStatus != .loading, state.stats == nil else { return .none }
                return load(&state)

            case .refresh:
                return load(&state)

            case let .statsResponse(.success(stats)):
                state.loadStatus = .idle
                state.stats = stats
                state.selectedTopic = nil
                state.selectedPart = nil
                return .none

            case let .statsResponse(.failure(error)):
                AppLogger.database.failure("학습 통계 조회 실패", error)
                client.reportError(error)
                state.loadStatus = .failed
                return .none

            case let .topicSelected(id):
                state.selectedTopic = id
                return .none

            case let .partSelected(id):
                state.selectedPart = id
                return .none

            case .wordsButtonTapped:
                guard let stats = state.stats, state.loadStatus == .idle else { return .none }
                return .send(.delegate(.navigate(.words(stats.words))))

            case .closeButtonTapped:
                if state.loadStatus == .loading { state.loadStatus = .idle }
                return .merge(.cancel(id: CancelID.load), .send(.delegate(.close)))

            case .delegate:
                return .none
            }
        }
    }

    private func load(_ state: inout State) -> Effect<Action> {
        state.loadStatus = .loading
        return .run { [client] send in
            await send(.statsResponse(Result { try await client.fetch() }))
        }
        .cancellable(id: CancelID.load, cancelInFlight: true)
    }
}
