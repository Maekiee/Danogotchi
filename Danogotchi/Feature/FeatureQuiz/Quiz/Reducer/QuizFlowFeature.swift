import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 퀴즈와 그 위에 뜨는 학습 완료
@Reducer
public struct QuizFlowFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        enum StartQuizStatus: Equatable { case idle, starting }

        var quiz: QuizFeature.State
        @Presents var complete: CompleteQuizFeature.State?
        @Presents var startFailureAlert: AlertState<Never>?
        var startQuizStatus = StartQuizStatus.idle

        public init(quizData: QuizData) {
            quiz = QuizFeature.State(quizData: quizData)
        }
    }

    public enum Action {
        case quiz(QuizFeature.Action)
        case complete(PresentationAction<CompleteQuizFeature.Action>)
        case startFailureAlert(PresentationAction<Never>)
        case nextQuizResponse(Result<StartQuizResult, Error>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.quizClient) var client

    public init() {}

    public var body: some ReducerOf<Self> {
        Scope(\.quiz, action: \.quiz) { QuizFeature() }
        Reduce { state, action in
            switch action {
            case let .quiz(.delegate(.completed(result))):
                state.complete = CompleteQuizFeature.State(result: result)
                return .none

            case .complete(.presented(.delegate)) where state.startQuizStatus == .starting:
                return .none

            case .quiz(.delegate(.aborted)), .complete(.presented(.delegate(.finish))):
                return .send(.delegate(.finished))

            case .complete(.presented(.delegate(.nextQuiz))):
                state.startQuizStatus = .starting
                return .run { [client] send in
                    await send(.nextQuizResponse(Result { try await client.startQuiz() }))
                }

            case let .nextQuizResponse(result):
                state.startQuizStatus = .idle
                switch result {
                case let .success(.success(quizData)):
                    restart(&state, with: quizData)
                case .success:
                    return .send(.delegate(.finished))
                case let .failure(error):
                    client.reportError(error)
                    state.startFailureAlert = .notice(TextState("학습을 시작하지 못했어요. 다시 시도해주세요."))
                }
                return .none

            case let .complete(.presented(.delegate(.retryIncorrect(words)))):
                restart(&state, with: QuizData(words: words, allWord: state.quiz.quizData.allWord))
                return .none

            case .quiz, .complete, .startFailureAlert, .delegate:
                return .none
            }
        }
        .ifLet(\.$complete, action: \.complete) { CompleteQuizFeature() }
        .ifLet(\.$startFailureAlert, action: \.startFailureAlert)
    }

    /// 학습 완료를 닫고 새 퀴즈로 바꾼다
    private func restart(_ state: inout State, with quizData: QuizData) {
        state.quiz = QuizFeature.State(quizData: quizData)
        state.complete = nil
    }
}

extension QuizFlowFeature.State {
    public var visibleScreen: VisibleScreen {
        complete == nil
            ? VisibleScreen(name: "QuizViewController", instance: quiz.session.id)
            : VisibleScreen(name: "CompleteQuizViewController")
    }
}
