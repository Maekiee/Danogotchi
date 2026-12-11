@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class EarnExperienceUseCaseTests {
    @Test func rewardUsesHistoryBeforeCurrentAnswerAndWrongAnswerEarnsNothing() throws {
        let context = makeInMemoryContext()
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let history = DefaultLearningHistoryRepository(context: context)
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: history,
                                                   petRepository: DefaultPetRepository(context: context),
                                                   analytics: NoopAnalyticsTracker())
        #expect(try (useCase.record(makeQuizAnswer(word, isCorrect: false))) == 0)
        #expect(try (useCase.record(makeQuizAnswer(word))) == 38)
        #expect(try (history.fetchHistory(vocabId: word.id).count) == 2)
        #expect(try (useCase.record(makeQuizAnswer(word))) == 26)
    }

    @Test func commitTracksQuizCompletedOnce() throws {
        let context = makeInMemoryContext()
        let pets = DefaultPetRepository(context: context)
        _ = try pets.createPet(makePet())
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                                   petRepository: pets,
                                                   analytics: analytics)

        _ = try useCase.commit(earned: 10, correct: 3, total: 4)

        #expect(analytics.events == [.quizCompleted(total: 4, correct: 3)])
    }

    @Test func commitWithoutPetDoesNotTrack() {
        let context = makeInMemoryContext()
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultEarnExperienceUseCase(learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
                                                   petRepository: DefaultPetRepository(context: context),
                                                   analytics: analytics)

        #expect(throws: Error.self) { try useCase.commit(earned: 10, correct: 3, total: 4) }
        #expect(analytics.events.isEmpty)
    }
}
