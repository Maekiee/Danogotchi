import Foundation

@MainActor
protocol LevelUpPetUseCase: Sendable {
    /// 정산 후 요구 경험치 충족 시 레벨업, 펫이 없으면 nil
    func execute() throws -> PetActionResult?
}

final class DefaultLevelUpPetUseCase: LevelUpPetUseCase {
    private let petRepository: PetRepository
    private let analytics: AnalyticsTracking
    private let now: () -> Date

    init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 저장 직전 레벨업 조건 재검사, 승급 시 경험치 0으로 초기화
    func execute() throws -> PetActionResult? {
        guard var pet = try petRepository.readPet() else { return nil }

        pet.state = pet.state.settled(now: now())
        let canLevelUp = pet.canLevelUp
        if canLevelUp {
            pet.level += 1
            pet.experience = 0
        }

        try petRepository.updatePet(pet)
        if canLevelUp {
            analytics.track(.petLeveledUp(level: pet.level))
        }

        return PetActionResult(
            info: PetDisplayInfo(pet: pet),
            rejection: canLevelUp ? nil : .notEnoughExperience
        )
    }
}
