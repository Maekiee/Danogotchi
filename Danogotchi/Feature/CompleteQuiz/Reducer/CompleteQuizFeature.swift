import ComposableArchitecture
import Foundation

@Reducer
struct CompleteQuizFeature {
    @ObservableState
    struct State: Equatable {
        let result: QuizResult

        var scoreText: String { "\(result.correct) / \(result.total)" }
        var summaryText: String {
            result.experience.perfectBonus > 0
                ? String(localized: "\(result.total)개 전부 정답! 보너스 +\(result.experience.perfectBonus)")
                : String(localized: "\(result.total)개를 학습했어요")
        }

        var correctCountText: String { String(localized: "\(result.correct)개") }
        var incorrectCountText: String { String(localized: "\(result.total - result.correct)개") }
        var experienceText: String { "+\(result.experience.total) EXP" }
        var hasIncorrectWords: Bool { !result.incorrectWords.isEmpty }
        /// 오답이 있으면 다시 풀기, 없으면 끝내기
        var secondaryTitle: String {
            hasIncorrectWords ? String(localized: "틀린 문제 다시 풀기") : String(localized: "학습 끝내기")
        }
    }

    enum Action {
        case primaryButtonTapped
        case secondaryButtonTapped
        case endLearningButtonTapped
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case nextQuiz
            case retryIncorrect([Vocab])
            case finish
        }
    }

    var body: some ReducerOf<Self> {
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
