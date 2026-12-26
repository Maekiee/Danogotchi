import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class EarnExperienceUseCaseTests {
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })
    private let stored = LockIsolated<Pet?>(nil)

    @Test func earnedExperienceAndPerfectBonusAreAddedAndTrackedOnce() throws {
        let pet = makePet(experience: 40, satiety: 30, hp: 12)
        stored.setValue(pet)

        let gain = try makeUseCase().execute(earned: 10, correct: 4, total: 4)

        var expected = pet
        expected.experience = 54
        #expect(gain == ExperienceGain(earned: 10, perfectBonus: 4))
        #expect(stored.value == expected, "경험치 말고는 바꾸지 않는다")
        #expect(analytics.trackCalls.value == [.quizCompleted(total: 4, correct: 4)])
    }

    @Test func missingPetThrowsAndIsNotTracked() {
        #expect(throws: PersistenceError.entityNotFound) { try makeUseCase().execute(earned: 10, correct: 3, total: 4) }
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test func failedSaveIsNotTracked() {
        let pet = makePet()
        let pets = MockPetRepository(
            readPetHandler: { pet },
            updatePetHandler: { _ in throw DomainError.storage(underlying: CocoaError(.fileWriteUnknown)) }
        )
        let useCase = DefaultEarnExperienceUseCase(petRepository: pets, analytics: analytics)

        #expect(throws: DomainError.self) { try useCase.execute(earned: 10, correct: 3, total: 4) }
        #expect(analytics.trackCalls.value.isEmpty)
    }

    private func makeUseCase() -> DefaultEarnExperienceUseCase {
        DefaultEarnExperienceUseCase(
            petRepository: MockPetRepository(
                readPetHandler: { [stored] in stored.value },
                updatePetHandler: { [stored] pet in stored.setValue(pet) }
            ),
            analytics: analytics
        )
    }
}
