import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class QuizFlowFeatureTests {
    private let words = makeQuizWords(4)

    @Test func startShowsQuizWithoutResult() {
        let store = makeStore()
        #expect(store.state.quiz.quizData.words == words)
        #expect(store.state.complete == nil)
        #expect(store.state.stopAlert == nil)
    }

    @Test func finishingActionsNotifyDelegate() async {
        let store = makeStore()
        let session = store.state.quiz.session.id
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: [])))))
        await store.send(.complete(.presented(.delegate(.finish))))
        await store.receive(\.delegate.finished)
        #expect(store.state.quiz.session.id == session, "닫을 때는 퀴즈가 바뀌지 않아 화면 진입을 다시 기록하지 않는다")
        await store.send(.quiz(.delegate(.aborted)))
        await store.receive(\.delegate.finished)
    }

    @Test func completionPresentsResult() async {
        let store = makeStore()
        let result = makeResult(incorrect: [words[0]])
        await store.send(.quiz(.delegate(.completed(result))))
        #expect(store.state.complete == CompleteQuizFeature.State(result: result))
    }

    @Test func closeAsksForConfirmationInsteadOfFinishing() async {
        let store = makeStore()
        await store.send(.quiz(.delegate(.closeTapped)))
        #expect(store.state.stopAlert == AlertState {
            TextState("학습 중단")
        } actions: {
            ButtonState(role: .cancel) { TextState("취소") }
            ButtonState(role: .destructive, action: .confirmTapped) { TextState("확인") }
        } message: {
            TextState("정말로 학습을 중단하시겠습니까?")
        })

        await store.send(.stopAlert(.presented(.confirmTapped)))
        await store.receive(\.delegate.finished)
    }

    @Test func retryingIncorrectWordsDismissesResultAndReplacesQuiz() async {
        let store = makeStore()
        let first = store.state.quiz.session.id
        let incorrect = [words[1]]
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: incorrect)))))
        await store.send(.complete(.presented(.delegate(.retryIncorrect(incorrect)))))

        #expect(store.state.complete == nil)
        #expect(store.state.quiz.quizData == QuizData(words: incorrect, allWord: words))
        #expect(store.state.quiz.session.id != first)
    }

    @Test func nextQuizReplacesQuizOrFinishesWhenWordsRunOut() async {
        let next = Array(words.reversed())
        let outcome = LockIsolated(StartQuizResult.success(QuizData(words: next, allWord: next)))
        let store = makeStore(startQuiz: { outcome.value })
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: [])))))
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.receive(\.nextQuizResponse.success)
        #expect(store.state.complete == nil)
        #expect(store.state.quiz.quizData.words == next)

        outcome.setValue(.notEnoughWords)
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: [])))))
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.receive(\.delegate.finished)
    }

    @Test func tapsWhileStartingNextQuizAreIgnored() async {
        let next = Array(words.reversed())
        let starts = LockIsolated(0)
        let (held, release) = AsyncStream<Void>.makeStream()
        let store = makeStore(startQuiz: {
            starts.withValue { $0 += 1 }
            for await _ in held {}
            return .success(QuizData(words: next, allWord: next))
        })
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: [words[0]])))))
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.send(.complete(.presented(.delegate(.retryIncorrect([words[0]])))))
        release.finish()
        await store.receive(\.nextQuizResponse.success)
        await store.finish()
        #expect(starts.value == 1)
        #expect(store.state.quiz.quizData.words == next)
        #expect(!store.state.isStartingQuiz)
    }

    @Test func nextQuizFailureShowsAlertOverResultAndReports() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(startQuiz: { throw CocoaError(.fileReadUnknown) },
                              reportError: { _ in reportCount.withValue { $0 += 1 } })
        await store.send(.quiz(.delegate(.completed(makeResult(incorrect: [])))))
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.receive(\.nextQuizResponse.failure)

        #expect(store.state.startFailureAlert != nil)
        #expect(store.state.complete != nil)
        #expect(reportCount.value == 1)
    }

    private func makeStore(
        startQuiz: @escaping @MainActor @Sendable () async throws -> StartQuizResult = { .noWords },
        reportError: @escaping @Sendable (Error) -> Void = { _ in }
    ) -> TestStoreOf<QuizFlowFeature> {
        let uuid = UUIDGenerator.incrementing
        let state = withDependencies {
            fixQuizDependencies(&$0, uuid: uuid)
        } operation: { [words] in
            QuizFlowFeature.State(quizData: QuizData(words: words, allWord: words))
        }
        let store = TestStore(initialState: state) {
            QuizFlowFeature()
        } withDependencies: {
            fixQuizDependencies(&$0, uuid: uuid)
            $0.quizClient.startQuiz = startQuiz
            $0.quizClient.reportError = reportError
        }
        store.exhaustivity = .off
        return store
    }

    private func makeResult(incorrect: [Vocab]) -> QuizResult {
        QuizResult(correct: 4 - incorrect.count, total: 4, incorrectWords: incorrect,
                   experience: ExperienceGain(earned: 20 * (4 - incorrect.count), perfectBonus: 0))
    }
}
