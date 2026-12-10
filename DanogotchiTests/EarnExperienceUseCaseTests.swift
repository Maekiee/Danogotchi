@testable import Danogotchi
import XCTest

final class EarnExperienceUseCaseTests: XCTestCase {
    func test_rewardUsesHistoryBeforeCurrentAnswerAndWrongAnswerEarnsNothing() throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let history = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: history,
                                                   petRepository: DefaultPetRepository(context: context),
                                                   analytics: NoopAnalyticsTracker())
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word, isCorrect: false)), 0)
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word)), 38)
        XCTAssertEqual(try history.fetchHistory(vocabId: word.id).count, 2)
        XCTAssertEqual(try useCase.record(makeQuizAnswer(word)), 26)
    }

    func test_commitTracksQuizCompletedOnce() throws {
        let context = makeInMemoryContext()
        let pets = DefaultPetRepository(context: context)
        _ = try pets.createPet(makePet())
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                                   petRepository: pets,
                                                   analytics: analytics)

        _ = try useCase.commit(earned: 10, correct: 3, total: 4)

        XCTAssertEqual(analytics.events, [.quizCompleted(total: 4, correct: 3)])
    }

    func test_commitWithoutPetDoesNotTrack() {
        let context = makeInMemoryContext()
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                                   petRepository: DefaultPetRepository(context: context),
                                                   analytics: analytics)

        XCTAssertThrowsError(try useCase.commit(earned: 10, correct: 3, total: 4))
        XCTAssertEqual(analytics.events, [])
    }
}
