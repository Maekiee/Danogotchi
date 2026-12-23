import Foundation

@MainActor
protocol EarnExperienceUseCase: Sendable {
    /// 학습을 마친 뒤 모은 경험치와 만점 보너스를 펫에 추가
    func execute(earned: Int, correct: Int, total: Int) throws -> ExperienceGain
}

struct DefaultEarnExperienceUseCase: EarnExperienceUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking

    func execute(earned: Int, correct: Int, total: Int) throws -> ExperienceGain {
        let gain = ExperienceGain(
            earned: earned,
            perfectBonus: ExperienceGain.perfectBonus(correct: correct, total: total)
        )
        try petRepository.addExperience(gain.total)
        analytics.track(.quizCompleted(total: total, correct: correct))
        return gain
    }
}
