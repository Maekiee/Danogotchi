import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

@Reducer
public struct OnboardingInterestFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum SelectStatus: Equatable { case idle, selecting }

        let topics = BookTopic.allCases.filter { $0 != .myBook }
        var selectedTopic: BookTopic?
        var selectStatus = SelectStatus.idle
        @Presents var alert: AlertState<Never>?

        var isNextEnabled: Bool { selectedTopic != nil && selectStatus == .idle }
    }

    public enum Action {
        case topicTapped(BookTopic)
        case nextButtonTapped
        case selectResponse(Result<Void, Error>)
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.onboardingClient) var client

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .topicTapped(topic):
                guard state.selectStatus == .idle else { return .none }
                state.selectedTopic = topic
                return .none

            case .nextButtonTapped:
                guard let topic = state.selectedTopic, state.selectStatus == .idle else { return .none }
                state.selectStatus = .selecting
                return .run { [client] send in
                    await send(.selectResponse(Result { try await client.selectInterest(topic) }))
                }

            case .selectResponse(.success):
                state.selectStatus = .idle
                return .send(.delegate(.finished))

            case let .selectResponse(.failure(error)):
                state.selectStatus = .idle
                client.reportError(error)
                state.alert = .notice(TextState("단어장을 받지 못했어요. 네트워크 연결을 확인하고 다시 시도해주세요."))
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
