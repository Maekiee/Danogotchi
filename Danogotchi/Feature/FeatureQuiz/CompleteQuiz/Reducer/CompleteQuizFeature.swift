import ComposableArchitecture
import Domain
import Foundation

@Reducer
public struct CompleteQuizFeature {
    @ObservableState
    public struct State: Equatable, Sendable {
        let result: QuizResult

        var summaryText: String {
            result.experience.perfectBonus > 0
                ? String(localized: "\(result.total)개 전부 정답! 보너스 +\(result.experience.perfectBonus)")
                : String(localized: "\(result.total)개를 학습했어요")
        }

        var hasIncorrectWords: Bool { !result.incorrectWords.isEmpty }
        var secondaryTitle: String {
            hasIncorrectWords ? String(localized: "틀린 문제 다시 풀기") : String(localized: "학습 끝내기")
        }
    }

    public enum Action {
        case primaryButtonTapped
        case secondaryButtonTapped
        case endLearningButtonTapped
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case nextQuiz
            case retryIncorrect([Vocab])
            case finish
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .primaryButtonTapped:
                .send(.delegate(.nextQuiz))
            case .secondaryButtonTapped:
                .send(.delegate(state.hasIncorrectWords ? .retryIncorrect(state.result.incorrectWords) : .finish))
            case .endLearningButtonTapped:
                .send(.delegate(.finish))
            case .delegate:
                .none
            }
        }
    }
}
