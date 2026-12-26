import Foundation

@MainActor
public protocol CarePetUseCase: Sendable {
    /// 정산 후 대상 수치 회복, 펫이 없으면 nil
    func execute(stat: PetCareStat) throws -> PetActionResult?
}

public struct DefaultCarePetUseCase: CarePetUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    public init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping @Sendable () -> Date) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 돌보기가 거절돼도 정산분 저장
    public func execute(stat: PetCareStat) throws -> PetActionResult? {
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

        return PetActionResult(info: PetStatus(pet: pet), rejection: rejection)
    }
}
