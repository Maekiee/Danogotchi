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
        await complete(store, makeResult(incorrect: []))
        await store.send(.complete(.presented(.delegate(.finish))))
        await store.receive(\.delegate.finished)
        #expect(store.state.quiz.session.id == session, "닫을 때는 퀴즈가 바뀌지 않아 화면 진입을 다시 기록하지 않는다")
        await store.send(.quiz(.delegate(.aborted)))
        await store.receive(\.delegate.finished)
    }

    @Test func completionPresentsResult() async {
        let store = makeStore()
        let result = makeResult(incorrect: [words[0]])
        await store.send(.quiz(.delegate(.completed(result)))) {
            $0.complete = CompleteQuizFeature.State(result: result)
        }
    }

    @Test func closeAsksForConfirmationInsteadOfFinishing() async {
        let store = makeStore()
        await store.send(.quiz(.delegate(.closeTapped))) {
            $0.stopAlert = AlertState {
                TextState("학습 중단")
            } actions: {
                ButtonState(role: .cancel) { TextState("취소") }
                ButtonState(role: .destructive, action: .confirmTapped) { TextState("확인") }
            } message: {
                TextState("정말로 학습을 중단하시겠습니까?")
            }
        }

        await store.send(.stopAlert(.presented(.confirmTapped))) {
            $0.stopAlert = nil
        }
        await store.receive(\.delegate.finished)
    }

    @Test func retryingIncorrectWordsDismissesResultAndReplacesQuiz() async {
        let store = makeStore()
        let first = store.state.quiz.session.id
        let incorrect = [words[1]]
        await complete(store, makeResult(incorrect: incorrect))
        let restarted = restartedQuiz(QuizData(words: incorrect, allWord: words))
        await store.send(.complete(.presented(.delegate(.retryIncorrect(incorrect))))) {
            $0.complete = nil
            $0.quiz = restarted
        }
        #expect(store.state.quiz.session.id != first)
    }

    @Test func nextQuizReplacesQuizOrFinishesWhenWordsRunOut() async {
        let next = Array(words.reversed())
        let outcome = LockIsolated(StartQuizResult.success(QuizData(words: next, allWord: next)))
        let store = makeStore(startQuiz: { outcome.value })
        await complete(store, makeResult(incorrect: []))
        await store.send(.complete(.presented(.delegate(.nextQuiz)))) {
            $0.isStartingQuiz = true
        }
        let restarted = restartedQuiz(QuizData(words: next, allWord: next))
        await store.receive(\.nextQuizResponse.success) {
            $0.isStartingQuiz = false
            $0.complete = nil
            $0.quiz = restarted
        }

        outcome.setValue(.notEnoughWords)
        await complete(store, makeResult(incorrect: []))
        await store.send(.complete(.presented(.delegate(.nextQuiz)))) {
            $0.isStartingQuiz = true
        }
        await store.receive(\.nextQuizResponse.success) {
            $0.isStartingQuiz = false
        }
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
        await complete(store, makeResult(incorrect: [words[0]]))
        await store.send(.complete(.presented(.delegate(.nextQuiz)))) {
            $0.isStartingQuiz = true
        }
        await store.send(.complete(.presented(.delegate(.nextQuiz))))
        await store.send(.complete(.presented(.delegate(.retryIncorrect([words[0]])))))
        release.finish()
        let restarted = restartedQuiz(QuizData(words: next, allWord: next))
        await store.receive(\.nextQuizResponse.success) {
            $0.isStartingQuiz = false
            $0.complete = nil
            $0.quiz = restarted
        }
        await store.finish()
        #expect(starts.value == 1)
    }

    @Test func nextQuizFailureShowsAlertOverResultAndReports() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(startQuiz: { throw CocoaError(.fileReadUnknown) },
                              reportError: { _ in reportCount.withValue { $0 += 1 } })
        await complete(store, makeResult(incorrect: []))
        await store.send(.complete(.presented(.delegate(.nextQuiz)))) {
            $0.isStartingQuiz = true
        }
        await store.receive(\.nextQuizResponse.failure) {
            $0.isStartingQuiz = false
            $0.startFailureAlert = .notice(TextState("학습을 시작하지 못했어요. 다시 시도해주세요."))
        }

        #expect(store.state.complete != nil)
        #expect(reportCount.value == 1)
    }

    private func complete(_ store: TestStoreOf<QuizFlowFeature>, _ result: QuizResult) async {
        await store.send(.quiz(.delegate(.completed(result)))) {
            $0.complete = CompleteQuizFeature.State(result: result)
        }
    }

    /// 처음 퀴즈가 0번 id를 쓰므로 다시 시작한 퀴즈는 1번 id를 쓴다
    private func restartedQuiz(_ quizData: QuizData) -> QuizFeature.State {
        withDependencies {
            fixDependencies(&$0, uuid: .constant(UUID(1)))
        } operation: {
            QuizFeature.State(quizData: quizData)
        }
    }

    private func fixDependencies(_ values: inout DependencyValues, uuid: UUIDGenerator) {
        fixQuizDependencies(&values, uuid: uuid)
        values.withRandomNumberGenerator = WithRandomNumberGenerator(FixedRandomNumberGenerator())
    }

    private func makeStore(
        startQuiz: @escaping @MainActor @Sendable () async throws -> StartQuizResult = { .noWords },
        reportError: @escaping @Sendable (Error) -> Void = { _ in }
    ) -> TestStoreOf<QuizFlowFeature> {
        let uuid = UUIDGenerator.incrementing
        let state = withDependencies {
            fixDependencies(&$0, uuid: uuid)
        } operation: { [words] in
            QuizFlowFeature.State(quizData: QuizData(words: words, allWord: words))
        }
        return TestStore(initialState: state) {
            QuizFlowFeature()
        } withDependencies: {
            fixDependencies(&$0, uuid: uuid)
            $0.quizClient.startQuiz = startQuiz
            $0.quizClient.reportError = reportError
        }
    }

    private func makeResult(incorrect: [Vocab]) -> QuizResult {
        QuizResult(correct: 4 - incorrect.count, total: 4, incorrectWords: incorrect,
                   experience: ExperienceGain(earned: 20 * (4 - incorrect.count), perfectBonus: 0))
    }
}
