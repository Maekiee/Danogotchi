import Foundation

@MainActor
protocol FetchPetStateUseCase: Sendable {
    /// 현재 시각까지 정산·저장 후 펫 상태 반환, 펫이 없으면 nil
    func execute() throws -> PetStatus?
}

struct DefaultFetchPetStateUseCase: FetchPetStateUseCase {
    let petRepository: PetRepository
    let now: @Sendable () -> Date

    /// 중복 정산 방지를 위해 조회 시에도 저장
    func execute() throws -> PetStatus? {
        guard var pet = try petRepository.readPet() else { return nil }

        pet.state = pet.state.settled(now: now())
        try petRepository.updatePet(pet)

        return PetStatus(pet: pet)
    }
}
