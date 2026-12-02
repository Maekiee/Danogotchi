import Foundation

protocol CarePetUseCase {
    /// 정산 후 대상 수치를 회복한다. 펫이 없으면 nil.
    func execute(stat: PetCareStat) throws -> PetActionResult?
}

final class DefaultCarePetUseCase: CarePetUseCase {
    private let petRepository: PetRepository
    private let now: () -> Date

    init(petRepository: PetRepository, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.now = now
    }

    /// 이미 100이거나 사망 상태여도 정산분은 저장한다 — 저장하지 않으면 경과 시간이 유실된다.
    func execute(stat: PetCareStat) throws -> PetActionResult? {
        guard var pet = try petRepository.readPet() else { return nil }

        let rejection: PetActionRejection?
        switch pet.state.cared(stat, now: now()) {
        case .success(let state):
            pet.state = state
            rejection = nil
        case .alreadyFull(let state):
            pet.state = state
            rejection = .alreadyFull
        case .dead(let state):
            pet.state = state
            rejection = .dead
        }

        try petRepository.updatePet(pet)

        return PetActionResult(info: PetDisplayInfo(pet: pet), rejection: rejection)
    }
}
