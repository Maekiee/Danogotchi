import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class RecordQuizAnswerUseCaseTests {
    private let word = makeQuizWords(1)[0]

    @Test func rewardUsesHistoryBeforeCurrentAnswerAndWrongAnswerEarnsNothing() throws {
        let histories = LockIsolated<[LearningHistory]>([])
        let useCase = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: MockLearningHistoryRepository(
            addHistoryHandler: { answer in histories.withValue { $0.append(answer.history) } },
            fetchHistoryHandler: { _ in histories.value }
        ))

        #expect(try useCase.execute(answer: makeQuizAnswer(word, isCorrect: false)) == 0)
        #expect(try useCase.execute(answer: makeQuizAnswer(word)) == 38)
        #expect(histories.value.count == 2)
        #expect(try useCase.execute(answer: makeQuizAnswer(word)) == 26)
    }

    /// 저장된 답안을 다시 보내도 그 답안은 지난 기록에서 뺀다
    @Test func savedAnswerIsNotCountedAsItsOwnHistory() throws {
        let answer = makeQuizAnswer(word)
        let useCase = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: MockLearningHistoryRepository(
            addHistoryHandler: { _ in },
            fetchHistoryHandler: { _ in [answer.history] }
        ))
        let firstTime = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: MockLearningHistoryRepository(
            addHistoryHandler: { _ in },
            fetchHistoryHandler: { _ in [] }
        ))

        #expect(try useCase.execute(answer: answer) == firstTime.execute(answer: answer))
    }

    /// 문제 번호가 회차의 문제 수를 벗어나면 기록을 읽지도 쓰지도 않는다
    @Test(arguments: [-1, 1])
    func invalidQuestionIndexIsRejectedBeforeSaving(questionIndex: Int) {
        let answer = makeQuizAnswer(word, questionIndex: questionIndex)
        let useCase = DefaultRecordQuizAnswerUseCase(learningHistoryRepository: MockLearningHistoryRepository())

        #expect(throws: StudyStatsDataError.invalidRecord) { try useCase.execute(answer: answer) }
    }
}
