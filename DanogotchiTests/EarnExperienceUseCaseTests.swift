import ConcurrencyExtras
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class EarnExperienceUseCaseTests {
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })

    @Test func earnedExperienceAndPerfectBonusAreAddedAndTrackedOnce() throws {
        let pets = MockPetRepository(addExperienceHandler: { $0 })
        let useCase = DefaultEarnExperienceUseCase(petRepository: pets, analytics: analytics)

        let gain = try useCase.execute(earned: 10, correct: 4, total: 4)

        #expect(gain == ExperienceGain(earned: 10, perfectBonus: 4))
        #expect(pets.addExperienceCalls.value == [14])
        #expect(analytics.trackCalls.value == [.quizCompleted(total: 4, correct: 4)])
    }

    @Test func failedSaveIsNotTracked() {
        let pets = MockPetRepository(addExperienceHandler: { _ in throw PersistenceError.entityNotFound })
        let useCase = DefaultEarnExperienceUseCase(petRepository: pets, analytics: analytics)

        #expect(throws: PersistenceError.self) { try useCase.execute(earned: 10, correct: 3, total: 4) }
        #expect(analytics.trackCalls.value.isEmpty)
    }
}
