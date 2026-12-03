import XCTest
@testable import Danogotchi

final class EarnExperienceUseCaseTests: XCTestCase {
    func test_rewardUsesHistoryBeforeCurrentAnswerAndWrongAnswerEarnsNothing() throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let history = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: history,
                                                    petRepository: DefaultPetRepository(context: context))
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word, isCorrect: false)), 0)
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word)), 38)
        XCTAssertEqual(try history.fetchHistory(vocabId: word.id).count, 2)
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word)), 26)
    }
}
