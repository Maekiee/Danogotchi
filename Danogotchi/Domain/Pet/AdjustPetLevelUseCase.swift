import Foundation

@MainActor
protocol AdjustPetLevelUseCase: Sendable {
    /// 요구 경험치와 무관하게 레벨 변경, 펫이 없으면 nil
    func execute(delta: Int) throws -> PetActionResult?
}

/// dev 빌드 테스트 버튼 전용, 경험치는 유지
struct DefaultAdjustPetLevelUseCase: AdjustPetLevelUseCase {
    let petRepository: PetRepository
    let now: @Sendable () -> Date

    func execute(delta: Int) throws -> PetActionResult? {
        guard let pet = try petRepository.readPet()?.adjustedLevel(by: delta, now: now()) else { return nil }
        try petRepository.updatePet(pet)

        return PetActionResult(info: PetStatus(pet: pet), rejection: nil)
    }
}
