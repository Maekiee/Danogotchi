import ComposableArchitecture
import Foundation

@Reducer
struct OnboardingInterestFeature {
    @ObservableState
    struct State: Equatable {
        /// 나의 단어장은 고르는 주제가 아니다
        let topics = BookTopic.allCases.filter { $0 != .myBook }
        var selectedTopic: BookTopic?
        var isLoading = false
        @Presents var alert: AlertState<Never>?

        var isNextEnabled: Bool { selectedTopic != nil && !isLoading }
    }

    enum Action {
        case topicTapped(BookTopic)
        case nextButtonTapped
        case selectResponse(Result<Void, Error>)
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.onboardingClient) var client

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .topicTapped(topic):
                // 받는 중에는 주제를 바꾸지 못한다
                guard !state.isLoading else { return .none }
                state.selectedTopic = topic
                return .none

            case .nextButtonTapped:
                guard let topic = state.selectedTopic, !state.isLoading else { return .none }
                state.isLoading = true
                return .run { [client] send in
                    await send(.selectResponse(Result { try await client.selectInterest(topic) }))
                }

            case .selectResponse(.success):
                state.isLoading = false
                return .send(.delegate(.finished))

            case .selectResponse(.failure):
                state.isLoading = false
                state.alert = .notice(TextState("단어장을 받지 못했어요. 네트워크 연결을 확인하고 다시 시도해주세요."))
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}
