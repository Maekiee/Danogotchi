import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class QuizFeatureTests {
    @Test func newQuizStartsNewSessionAndUnansweredQuizStoresNothing() async {
        let uuidCount = LockIsolated(0)
        let first = Fixture(uuidCount: uuidCount)
        #expect(first.records.value.isEmpty)
        await first.answer()
        let next = Fixture(uuidCount: uuidCount)
        await next.answer()
        // 다음 문제로 넘어가기를 기다리지 않는다
        await first.store.skipInFlightEffects()
        await next.store.skipInFlightEffects()

        #expect(first.records.value.first?.session.id != next.records.value.first?.session.id)
        #expect(first.records.value.first?.session.startedAt == statsDate())
        #expect(first.records.value.first?.history.questionIndex == 0)
        #expect(next.records.value.first?.history.questionIndex == 0)
    }

    @Test func answerFailureRetainsSelectionAndRetryRecordsOnce() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        await fixture.choose(fixture.store.state.correctIndex)
        await fixture.store.receive(\.recordResponse.failure) {
            $0.alert = .saveFailure(isRetryable: true)
        }
        #expect(fixture.store.state.selectedIndex == nil)
        #expect(!fixture.store.state.canAnswer)
        #expect(fixture.commits.value.isEmpty)

        // 저장 실패 중에는 넘어가지 않고 다른 답도 받지 않는다
        await fixture.store.send(.advance)
        await fixture.store.send(.choiceTapped((fixture.store.state.correctIndex + 1) % 4))
        #expect(fixture.records.value.count == 1)

        fixture.failsRecord.setValue(false)
        await fixture.store.send(.alert(.presented(.retryTapped))) {
            $0.alert = nil
        }
        await fixture.receiveRecord(selected: fixture.store.state.correctIndex)
        #expect(fixture.records.value.count == 2)
        #expect(fixture.records.value.first == fixture.records.value.last)

        await fixture.finish(with: fixture.result(correct: 1, earned: 20))
    }

    @Test func commitRetryDoesNotRecordAnswersOrCompleteTwice() async {
        let fixture = Fixture()
        await fixture.answer()
        fixture.failsCommit.setValue(true)
        await fixture.clock.advance(by: .seconds(1))
        await fixture.store.receive(\.advance) {
            $0.phase = .unsavedResult
        }
        await fixture.store.receive(\.commitResponse.failure) {
            $0.alert = .saveFailure(isRetryable: true)
        }
        #expect(fixture.commits.value.count == 1)
        #expect(fixture.refreshCount.value == 0)
        await fixture.store.send(.advance)
        #expect(fixture.commits.value.count == 1)

        fixture.failsCommit.setValue(false)
        await fixture.store.send(.alert(.presented(.retryTapped))) {
            $0.alert = nil
        }
        await fixture.receiveCommit(result: fixture.result(correct: 1, earned: 20))
        #expect(fixture.records.value.count == 1)
        #expect(fixture.commits.value.count == 2)
        #expect(fixture.commits.value.last?.first == 20)
        #expect(fixture.refreshCount.value == 1)
    }

    @Test func missingWordIsUnrecoverableSoRetryIsNotOffered() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        fixture.failsAsMissingEntity.setValue(true)
        await fixture.choose(fixture.store.state.correctIndex)
        await fixture.store.receive(\.recordResponse.failure) {
            $0.alert = .saveFailure(isRetryable: false)
        }

        #expect(fixture.store.state.selectedIndex == nil)
        #expect(!fixture.store.state.canAnswer)
    }

    @Test func endingFailedSessionIgnoresNextQuestionAndAnswers() async {
        let fixture = Fixture()
        fixture.failsRecord.setValue(true)
        await fixture.choose(fixture.store.state.correctIndex)
        await fixture.store.receive(\.recordResponse.failure) {
            $0.alert = .saveFailure(isRetryable: true)
        }
        await fixture.store.send(.alert(.presented(.endTapped))) {
            $0.alert = nil
            $0.phase = .ended
        }
        await fixture.store.receive(\.delegate.aborted)

        fixture.failsRecord.setValue(false)
        await fixture.store.send(.advance)
        await fixture.store.send(.choiceTapped(fixture.store.state.correctIndex))
        #expect(fixture.records.value.count == 1)
        #expect(fixture.commits.value.isEmpty)
    }

    @Test func distinctChoicesGradeAnswersAndAccumulateSessionResult() async {
        let fixture = Fixture(questionCount: 2)
        #expect(Set(fixture.store.state.choices).count == 4)
        await fixture.answer()

        // 1초 뒤 다음 문제로 넘어간다
        await fixture.clock.advance(by: .seconds(1))
        // 보기를 무작위로 섞어 결과를 미리 알 수 없으므로 이 액션만 끄고, 보기는 따로 확인한다
        await fixture.store.withExhaustivity(.off) {
            await fixture.store.receive(\.advance) {
                $0.phase = .acceptingAnswer
                $0.index = 1
                $0.selectedIndex = nil
            }
        }
        #expect(Set(fixture.store.state.choices).count == 4)
        #expect(fixture.store.state.choices[fixture.store.state.correctIndex] == fixture.words[1].meaning)
        #expect(fixture.store.state.canAnswer)
        #expect(fixture.store.state.progressTitle == "2 / 2")
        await fixture.answer(correct: false)
        #expect(fixture.store.state.selectedIndex != fixture.store.state.correctIndex)

        await fixture.finish(with: fixture.result(correct: 1, earned: 20, incorrect: [fixture.words[1]]))
        #expect(fixture.records.value.map(\.history.questionIndex) == [0, 1])
        #expect(Set(fixture.records.value.map(\.session.id)).count == 1)
    }

    @Test func reminderFailureDoesNotRetryAlreadySavedExperience() async {
        let fixture = Fixture()
        fixture.failsRefresh.setValue(true)
        await fixture.answer()
        await fixture.finish(with: fixture.result(correct: 1, earned: 20))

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
    /// 지금까지 만든 id 수, 다음 답안의 id를 미리 안다
    private let uuidCount: LockIsolated<Int>
    let words: [Vocab]
    let store: TestStoreOf<QuizFeature>

    init(questionCount: Int = 1, uuidCount: LockIsolated<Int> = LockIsolated(0)) {
        self.uuidCount = uuidCount
        let uuid = UUIDGenerator {
            uuidCount.withValue {
                defer { $0 += 1 }
                return UUID($0)
            }
        }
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
    }

    /// 지금 문제에 답하고 저장이 끝나기를 기다린다
    func answer(correct: Bool = true) async {
        let index = store.state.correctIndex
        let selected = correct ? index : (index + 1) % 4
        await choose(selected)
        await receiveRecord(selected: selected)
    }

    /// 보기를 고르면 저장하기 전까지 그 답을 들고 있다
    func choose(_ selected: Int) async {
        let word = words[store.state.index]
        let pending = QuizFeature.State.PendingAnswer(word: word, selectedIndex: selected, answer: QuizAnswer(
            id: UUID(uuidCount.value), word: word, isCorrect: selected == store.state.correctIndex,
            createAt: statsDate(), session: store.state.session, questionIndex: store.state.index
        ))
        await store.send(.choiceTapped(selected)) {
            $0.phase = .unsavedAnswer(pending)
        }
    }

    /// 저장된 답을 채점한다
    func receiveRecord(selected: Int) async {
        let word = words[store.state.index]
        await store.receive(\.recordResponse.success) {
            $0.phase = .answered
            $0.selectedIndex = selected
            if selected == $0.correctIndex {
                $0.correctCount += 1
                $0.earnedExperience += 20
            } else {
                $0.incorrectWords.append(word)
            }
        }
    }

    /// 마지막 문제에서 1초 뒤 결과를 저장하고 끝낸다
    func finish(with result: QuizResult) async {
        await clock.advance(by: .seconds(1))
        await store.receive(\.advance) {
            $0.phase = .unsavedResult
        }
        await receiveCommit(result: result)
    }

    func receiveCommit(result: QuizResult) async {
        await store.receive(\.commitResponse.success) {
            $0.phase = .completed
        }
        await store.receive(\.delegate.completed, result)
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
