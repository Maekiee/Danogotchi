import ComposableArchitecture
import Foundation

/// 퀴즈와 그 위에 뜨는 학습 완료
@Reducer
struct QuizFlowFeature {
    @ObservableState
    struct State: Equatable {
        var quiz: QuizFeature.State
        @Presents var complete: CompleteQuizFeature.State?
        @Presents var stopAlert: AlertState<Action.StopAlert>?
        @Presents var startFailureAlert: AlertState<Never>?
        var isStartingQuiz = false

        init(quizData: QuizData) {
            quiz = QuizFeature.State(quizData: quizData)
        }
    }

    enum Action {
        case quiz(QuizFeature.Action)
        case complete(PresentationAction<CompleteQuizFeature.Action>)
        case stopAlert(PresentationAction<StopAlert>)
        case startFailureAlert(PresentationAction<Never>)
        case nextQuizResponse(Result<StartQuizResult, Error>)
        case delegate(Delegate)

        enum StopAlert: Equatable {
            case confirmTapped
        }

        @CasePathable
        enum Delegate: Equatable {
            case finished
        }
    }

    @Dependency(\.quizClient) var client

    var body: some ReducerOf<Self> {
        Scope(state: \.quiz, action: \.quiz) { QuizFeature() }
        Reduce { state, action in
            switch action {
            case .quiz(.delegate(.closeTapped)):
                state.stopAlert = .stopQuiz
                return .none

            case let .quiz(.delegate(.completed(result))):
                state.complete = CompleteQuizFeature.State(result: result)
                return .none

            case .complete(.presented(.delegate)) where state.isStartingQuiz:
                return .none

            case .quiz(.delegate(.aborted)), .stopAlert(.presented(.confirmTapped)),
                 .complete(.presented(.delegate(.finish))):
                return .send(.delegate(.finished))

            case .quiz:
                if state.quiz.alert != nil { state.stopAlert = nil }
                return .none

            case .complete(.presented(.delegate(.nextQuiz))):
                state.isStartingQuiz = true
                return .run { [client] send in
                    await send(.nextQuizResponse(Result { try await client.startQuiz() }))
                }

            case let .nextQuizResponse(result):
                state.isStartingQuiz = false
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

            case .complete, .stopAlert, .startFailureAlert, .delegate:
                return .none
            }
        }
        .ifLet(\.$complete, action: \.complete) { CompleteQuizFeature() }
        .ifLet(\.$stopAlert, action: \.stopAlert)
        .ifLet(\.$startFailureAlert, action: \.startFailureAlert)
    }

    /// 학습 완료를 닫고 새 퀴즈로 바꾼다
    private func restart(_ state: inout State, with quizData: QuizData) {
        state.quiz = QuizFeature.State(quizData: quizData)
        state.complete = nil
    }
}

extension AlertState where Action == QuizFlowFeature.Action.StopAlert {
    static var stopQuiz: Self {
        Self {
            TextState("학습 중단")
        } actions: {
            ButtonState(role: .cancel) { TextState("취소") }
            ButtonState(role: .destructive, action: .confirmTapped) { TextState("확인") }
        } message: {
            TextState("정말로 학습을 중단하시겠습니까?")
        }
    }
}

extension QuizFlowFeature.State {
    var visibleScreen: VisibleScreen {
        complete == nil
            ? VisibleScreen(name: "QuizViewController", instance: quiz.session.id)
            : VisibleScreen(name: "CompleteQuizViewController")
    }
}
