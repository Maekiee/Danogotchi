import Foundation

@MainActor
public protocol LevelUpPetUseCase: Sendable {
    /// 정산 후 요구 경험치 충족 시 레벨업, 펫이 없으면 nil
    func execute() throws -> PetActionResult?
}

public struct DefaultLevelUpPetUseCase: LevelUpPetUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    public init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping @Sendable () -> Date) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 저장 직전 레벨업 조건 재검사, 거절돼도 정산분 저장
    public func execute() throws -> PetActionResult? {
        guard let pet = try petRepository.readPet() else { return nil }

        let updated = pet.leveledUp(now: now())
        try petRepository.updatePet(updated)

        guard updated.level > pet.level else {
            return PetActionResult(info: PetStatus(pet: updated), rejection: updated.isDead ? .dead : .notEnoughExperience)
        }
        analytics.track(.petLeveledUp(level: updated.level))
        return PetActionResult(info: PetStatus(pet: updated), rejection: nil)
    }
}
