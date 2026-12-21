import Foundation

@MainActor
protocol FetchPetStateUseCase: Sendable {
    /// 현재 시각까지 정산·저장 후 표시 정보 반환, 펫이 없으면 nil
    func execute() throws -> PetDisplayInfo?
}

final class DefaultFetchPetStateUseCase: FetchPetStateUseCase {
    private let petRepository: PetRepository
    private let now: () -> Date

    init(petRepository: PetRepository, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.now = now
    }

    /// 중복 정산 방지를 위해 조회 시에도 저장
    func execute() throws -> PetDisplayInfo? {
        guard var pet = try petRepository.readPet() else { return nil }

        pet.state = pet.state.settled(now: now())
        try petRepository.updatePet(pet)

        return PetDisplayInfo(pet: pet)
    }
}
