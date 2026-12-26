import Foundation

@MainActor
public protocol RevivePetUseCase: Sendable {
    /// 사망 상태에서만 HP·돌봄 수치 복구, 펫이 없으면 nil
    func execute() throws -> PetActionResult?
}

public struct DefaultRevivePetUseCase: RevivePetUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking
    let now: @Sendable () -> Date

    public init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping @Sendable () -> Date) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 복구와 페널티를 한 번에 저장
    public func execute() throws -> PetActionResult? {
        guard let pet = try petRepository.readPet() else { return nil }

        let settled: Pet
        let rejection: PetActionRejection?
        switch pet.revived(now: now()) {
        case let .success(updated):
            settled = updated
            rejection = nil

        case let .alive(updated):
            settled = updated
            rejection = .alive
        }

        try petRepository.updatePet(settled)
        if rejection == nil {
            analytics.track(.petRevived)
        }

        return PetActionResult(info: PetStatus(pet: settled), rejection: rejection)
    }
}
