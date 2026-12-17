import Foundation

@MainActor
protocol AdjustPetLevelUseCase: Sendable {
    /// 요구 경험치와 무관하게 레벨 변경, 펫이 없으면 nil
    func execute(delta: Int) throws -> PetActionResult?
}

/// dev 빌드 테스트 버튼 전용, 경험치는 유지
final class DefaultAdjustPetLevelUseCase: AdjustPetLevelUseCase {
    private let petRepository: PetRepository
    private let now: () -> Date

    init(petRepository: PetRepository, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.now = now
    }

    func execute(delta: Int) throws -> PetActionResult? {
        guard var pet = try petRepository.readPet() else { return nil }

        pet.state = pet.state.settled(now: now())
        pet.level = min(max(0, pet.level + delta), Pet.maxLevel)
        try petRepository.updatePet(pet)

        return PetActionResult(info: PetDisplayInfo(pet: pet), rejection: nil)
    }
}
