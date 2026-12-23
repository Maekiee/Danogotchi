import Foundation

@MainActor
protocol LevelUpPetUseCase: Sendable {
    /// 정산 후 요구 경험치 충족 시 레벨업, 펫이 없으면 nil
    func execute() throws -> PetActionResult?
}

struct DefaultLevelUpPetUseCase: LevelUpPetUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    /// 저장 직전 레벨업 조건 재검사, 거절돼도 정산분 저장
    func execute() throws -> PetActionResult? {
        guard let pet = try petRepository.readPet() else { return nil }

        switch pet.leveledUp(now: now()) {
        case let .success(updated):
            try petRepository.updatePet(updated)
            analytics.track(.petLeveledUp(level: updated.level))
            return PetActionResult(info: PetStatus(pet: updated), rejection: nil)

        case let .notEnoughExperience(updated):
            try petRepository.updatePet(updated)
            return PetActionResult(info: PetStatus(pet: updated), rejection: .notEnoughExperience)
        }
    }
}
