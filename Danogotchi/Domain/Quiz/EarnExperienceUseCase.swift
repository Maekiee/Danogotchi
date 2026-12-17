import Foundation

@MainActor
protocol EarnExperienceUseCase: Sendable {
    func record(_ answer: QuizAnswer) throws -> Int
    func commit(earned: Int, correct: Int, total: Int) throws -> ExperienceGain
}

final class DefaultEarnExperienceUseCase: EarnExperienceUseCase {
    private let learningHistoryRepository: LearningHistoryRepository
    private let petRepository: PetRepository
    private let analytics: AnalyticsTracking

    init(
        learningHistoryRepository: LearningHistoryRepository,
        petRepository: PetRepository,
        analytics: AnalyticsTracking
    ) {
        self.learningHistoryRepository = learningHistoryRepository
        self.petRepository = petRepository
        self.analytics = analytics
    }

    func record(_ answer: QuizAnswer) throws -> Int {
        let value = answer.history
        let stats = try learningHistoryRepository.fetchHistory(vocabId: value.vocabId)
            .filter { $0.id != value.id }
            .statsByVocab()[value.vocabId]
        try learningHistoryRepository.addHistory(answer)
        return value.isCorrect ? stats.experienceReward : 0
    }

    func commit(earned: Int, correct: Int, total: Int) throws -> ExperienceGain {
        let bonus = ExperienceGain.perfectBonus(correct: correct, total: total)
        guard try petRepository.addExperience(earned + bonus) != nil else {
            throw PersistenceError.entityNotFound
        }
        analytics.track(.quizCompleted(total: total, correct: correct))
        return ExperienceGain(earned: earned, perfectBonus: bonus)
    }
}
