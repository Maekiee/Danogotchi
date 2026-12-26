import Foundation

@MainActor
public protocol FetchPetStateUseCase: Sendable {
    /// 현재 시각까지 정산·저장 후 펫 상태 반환, 펫이 없으면 nil
    func execute() throws -> PetStatus?
}

public struct DefaultFetchPetStateUseCase: FetchPetStateUseCase {
    let petRepository: PetRepository
    let now: @Sendable () -> Date

    public init(petRepository: PetRepository, now: @escaping @Sendable () -> Date) {
        self.petRepository = petRepository
        self.now = now
    }

    /// 중복 정산 방지를 위해 조회 시에도 저장
    public func execute() throws -> PetStatus? {
        guard let pet = try petRepository.readPet()?.settled(now: now()) else { return nil }

        try petRepository.updatePet(pet)

        return PetStatus(pet: pet)
    }
}
