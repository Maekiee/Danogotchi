import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class CompleteQuizFeatureTests {
    @Test func perfectResultShowsBonusSummaryAndOffersOnlyFinish() async {
        let gain = ExperienceGain(earned: 80, perfectBonus: 20)
        let store = makeStore(correct: 4, total: 4, incorrect: [], experience: gain)

        #expect(store.state.scoreText == "4 / 4")
        #expect(store.state.summaryText == String(localized: "\(4)개 전부 정답! 보너스 +\(20)"))
        #expect(store.state.correctCountText == String(localized: "\(4)개"))
        #expect(store.state.incorrectCountText == String(localized: "\(0)개"))
        #expect(store.state.experienceText == "+\(gain.total) EXP")
        #expect(store.state.secondaryTitle == String(localized: "학습 끝내기"))
        #expect(!store.state.hasIncorrectWords)

        await store.send(.secondaryButtonTapped)
        await store.receive(\.delegate.finish)
    }

    @Test func imperfectResultOffersRetryOfIncorrectWordsAndShowsEndLearning() async {
        let words = makeQuizWords(4)
        let incorrect = [words[1], words[3]]
        let store = makeStore(correct: 2, total: 4, incorrect: incorrect,
                              experience: ExperienceGain(earned: 40, perfectBonus: 0))

        #expect(store.state.summaryText == String(localized: "\(4)개를 학습했어요"))
        #expect(store.state.correctCountText == String(localized: "\(2)개"))
        #expect(store.state.incorrectCountText == String(localized: "\(2)개"))
        #expect(store.state.secondaryTitle == String(localized: "틀린 문제 다시 풀기"))
        #expect(store.state.hasIncorrectWords)

        await store.send(.secondaryButtonTapped)
        await store.receive(\.delegate.retryIncorrect, incorrect)
    }

    @Test func primaryAndEndLearningButtonsMapToFixedActions() async {
        let store = makeStore(correct: 1, total: 4, incorrect: makeQuizWords(3),
                              experience: ExperienceGain(earned: 20, perfectBonus: 0))

        await store.send(.primaryButtonTapped)
        await store.receive(\.delegate.nextQuiz)
        await store.send(.primaryButtonTapped)
        await store.receive(\.delegate.nextQuiz)
        await store.send(.endLearningButtonTapped)
        await store.receive(\.delegate.finish)
    }

    private func makeStore(
        correct: Int, total: Int, incorrect: [Vocab], experience: ExperienceGain
    ) -> TestStoreOf<CompleteQuizFeature> {
        TestStore(initialState: CompleteQuizFeature.State(result: QuizResult(
            correct: correct, total: total, incorrectWords: incorrect, experience: experience
        ))) {
            CompleteQuizFeature()
        }
    }
}
