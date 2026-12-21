import Foundation

@MainActor
protocol CarePetUseCase: Sendable {
    /// 정산 후 대상 수치 회복, 펫이 없으면 nil
    func execute(stat: PetCareStat) throws -> PetActionResult?
}

final class DefaultCarePetUseCase: CarePetUseCase {
    private let petRepository: PetRepository
    private let analytics: AnalyticsTracking
    private let now: () -> Date

    init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 돌보기가 거절돼도 정산분 저장
    func execute(stat: PetCareStat) throws -> PetActionResult? {
        guard var pet = try petRepository.readPet() else { return nil }

        let rejection: PetActionRejection?
        switch pet.state.cared(stat, now: now()) {
        case let .success(state):
            pet.state = state
            rejection = nil
        case let .alreadyFull(state):
            pet.state = state
            rejection = .alreadyFull
        case let .dead(state):
            pet.state = state
            rejection = .dead
        }

        try petRepository.updatePet(pet)
        if rejection == nil {
            analytics.track(.petCared(stat: stat))
        }

        return PetActionResult(info: PetDisplayInfo(pet: pet), rejection: rejection)
    }
}
