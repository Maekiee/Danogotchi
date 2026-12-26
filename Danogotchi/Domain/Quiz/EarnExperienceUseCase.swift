import Foundation

@MainActor
public protocol EarnExperienceUseCase: Sendable {
    /// 학습을 마친 뒤 모은 경험치와 만점 보너스를 펫에 추가
    func execute(earned: Int, correct: Int, total: Int) throws -> ExperienceGain
}

public struct DefaultEarnExperienceUseCase: EarnExperienceUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking

    public init(petRepository: PetRepository, analytics: AnalyticsTracking) {
        self.petRepository = petRepository
        self.analytics = analytics
    }

    public func execute(earned: Int, correct: Int, total: Int) throws -> ExperienceGain {
        guard var pet = try petRepository.readPet() else { throw PersistenceError.entityNotFound }

        let gain = ExperienceGain(
            earned: earned,
            perfectBonus: ExperienceGain.perfectBonus(correct: correct, total: total)
        )
        pet.experience += gain.total
        try petRepository.updatePet(pet)
        analytics.track(.quizCompleted(total: total, correct: correct))
        return gain
    }
}
