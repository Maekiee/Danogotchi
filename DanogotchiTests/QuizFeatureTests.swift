import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class QuizFeatureTests {
    @Test func newQuizStartsNewSessionAndUnansweredQuizStoresNothing() async {
        let uuid = UUIDGenerator.incrementing
        let first = Fixture(uuid: uuid)
        #expect(first.records.value.isEmpty)
        await first.answer()
        let next = Fixture(uuid: uuid)
        await next.answer()

        #expect(first.records.value.first?.session.id != next.records.value.first?.session.id)
        #expect(first.records.value.first?.session.startedAt == statsDate())
        #expect(first.records.value.first?.history.questionIndex == 0)
        #expect(next.records.value.first?.history.questionIndex == 0)
    }

    @Test func answerFailureRetainsSelectionAndRetryRecordsOnce() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        await fixture.store.send(.choiceTapped(fixture.store.state.correctIndex))
        await fixture.store.receive(\.recordResponse.failure)
        #expect(fixture.store.state.alert == .saveFailure(isRetryable: true))
        #expect(fixture.store.state.selectedIndex == nil)
        #expect(!fixture.store.state.canAnswer)
        #expect(fixture.commits.value.isEmpty)

        // 저장 실패 중에는 넘어가지 않고 다른 답도 받지 않는다
        await fixture.store.send(.advance)
        await fixture.store.send(.choiceTapped((fixture.store.state.correctIndex + 1) % 4))
        #expect(fixture.records.value.count == 1)

        fixture.failsRecord.setValue(false)
        await fixture.store.send(.alert(.presented(.retryTapped)))
        await fixture.store.receive(\.recordResponse.success)
        #expect(fixture.records.value.count == 2)
        #expect(fixture.records.value.first == fixture.records.value.last)
        #expect(fixture.store.state.selectedIndex == fixture.store.state.correctIndex)

        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(\.delegate.completed, fixture.result(correct: 1, earned: 20))
    }

    @Test func commitRetryDoesNotRecordAnswersOrCompleteTwice() async {
        let fixture = Fixture()
        await fixture.answer()
        fixture.failsCommit.setValue(true)
        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(\.commitResponse.failure)
        #expect(fixture.store.state.alert == .saveFailure(isRetryable: true))
        #expect(fixture.commits.value.count == 1)
        #expect(fixture.refreshCount.value == 0)
        await fixture.store.send(.advance)
        #expect(fixture.commits.value.count == 1)

        fixture.failsCommit.setValue(false)
        await fixture.store.send(.alert(.presented(.retryTapped)))
        await fixture.store.receive(\.delegate.completed, fixture.result(correct: 1, earned: 20))
        #expect(fixture.records.value.count == 1)
        #expect(fixture.commits.value.count == 2)
        #expect(fixture.commits.value.last?.first == 20)
        #expect(fixture.refreshCount.value == 1)
    }

    @Test func missingWordIsUnrecoverableSoRetryIsNotOffered() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        fixture.failsAsMissingEntity.setValue(true)
        await fixture.store.send(.choiceTapped(fixture.store.state.correctIndex))
        await fixture.store.receive(\.recordResponse.failure)

        #expect(fixture.store.state.alert == .saveFailure(isRetryable: false))
        #expect(fixture.store.state.selectedIndex == nil)
        #expect(!fixture.store.state.canAnswer)
    }

    @Test func endingFailedSessionIgnoresNextQuestionAndAnswers() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        await fixture.store.send(.choiceTapped(fixture.store.state.correctIndex))
        await fixture.store.receive(\.recordResponse.failure)
        await fixture.store.send(.alert(.presented(.endTapped)))
        await fixture.store.receive(\.delegate.aborted)

        fixture.failsRecord.setValue(false)
        await fixture.store.send(.advance)
        await fixture.store.send(.choiceTapped(fixture.store.state.correctIndex))
        #expect(fixture.store.state.phase == .ended)
        #expect(fixture.records.value.count == 1)
        #expect(fixture.commits.value.isEmpty)
    }

    @Test func distinctChoicesGradeAnswersAndAccumulateSessionResult() async {
        let fixture = Fixture(questionCount: 2)
        #expect(Set(fixture.store.state.choices).count == 4)
        await fixture.answer()
        #expect(fixture.store.state.selectedIndex == fixture.store.state.correctIndex)

        // 1초 뒤 다음 문제로 넘어간다
        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(\.advance)
        #expect(fixture.store.state.canAnswer)
        #expect(fixture.store.state.progressTitle == "2 / 2")
        await fixture.answer(correct: false)
        #expect(fixture.store.state.selectedIndex != nil)
        #expect(fixture.store.state.selectedIndex != fixture.store.state.correctIndex)

        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(
            \.delegate.completed, fixture.result(correct: 1, earned: 20, incorrect: [fixture.words[1]])
        )
        #expect(fixture.records.value.map(\.history.questionIndex) == [0, 1])
        #expect(Set(fixture.records.value.map(\.session.id)).count == 1)
    }

    @Test func reminderFailureDoesNotRetryAlreadySavedExperience() async {
        let fixture = Fixture()
        fixture.failsRefresh.setValue(true)
        await fixture.answer()
        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(\.delegate.completed, fixture.result(correct: 1, earned: 20))

        #expect(fixture.commits.value.count == 1)
        #expect(fixture.store.state.alert == nil)
        #expect(fixture.reportCount.value == 1, "알림 갱신 실패는 화면을 막지 않고 한 번 보고한다")
    }
}

@MainActor
private final class Fixture {
    let records = LockIsolated<[QuizAnswer]>([])
    let commits = LockIsolated<[[Int]]>([])
    let refreshCount = LockIsolated(0)
    let reportCount = LockIsolated(0)
    let failsRecord = LockIsolated(false)
    let failsCommit = LockIsolated(false)
    /// 켜면 저장 실패 대신 복구할 수 없는 대상 부재를 던진다
    let failsAsMissingEntity = LockIsolated(false)
    let failsRefresh = LockIsolated(false)
    let clock = TestClock()
    let words: [Vocab]
    let store: TestStoreOf<QuizFeature>

    init(questionCount: Int = 1, uuid: UUIDGenerator = .incrementing) {
        let all = makeQuizWords(4)
        let words = Array(all.prefix(questionCount))
        self.words = words
        let state = withDependencies {
            fixQuizDependencies(&$0, uuid: uuid)
        } operation: {
            QuizFeature.State(quizData: QuizData(words: words, allWord: all))
        }
        store = TestStore(initialState: state) {
            QuizFeature()
        } withDependencies: { [records, commits, refreshCount, reportCount, failsRecord, failsCommit,
                               failsAsMissingEntity, failsRefresh, clock] in
                fixQuizDependencies(&$0, uuid: uuid)
                $0.continuousClock = clock
                let failure: @Sendable () -> Error = {
                    if failsAsMissingEntity.value { return PersistenceError.entityNotFound }
                    return CocoaError(.fileWriteOutOfSpace)
                }
                $0.quizClient.record = { answer in
                    records.withValue { $0.append(answer) }
                    if failsRecord.value { throw failure() }
                    return answer.history.isCorrect ? 20 : 0
                }
                $0.quizClient.commit = { earned, correct, total in
                    commits.withValue { $0.append([earned, correct, total]) }
                    if failsCommit.value { throw failure() }
                    return ExperienceGain(earned: earned, perfectBonus: ExperienceGain.perfectBonus(correct: correct, total: total))
                }
                $0.quizClient.refreshReminder = {
                    refreshCount.withValue { $0 += 1 }
                    if failsRefresh.value { throw CocoaError(.fileReadUnknown) }
                }
                $0.quizClient.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        store.exhaustivity = .off
    }

    /// 지금 문제에 답하고 저장이 끝나기를 기다린다
    func answer(correct: Bool = true) async {
        let index = store.state.correctIndex
        await store.send(.choiceTapped(correct ? index : (index + 1) % 4))
        await store.receive(\.recordResponse.success)
    }

    func result(correct: Int, earned: Int, incorrect: [Vocab] = []) -> QuizResult {
        QuizResult(
            correct: correct, total: words.count, incorrectWords: incorrect,
            experience: ExperienceGain(
                earned: earned, perfectBonus: ExperienceGain.perfectBonus(correct: correct, total: words.count)
            )
        )
    }
}
