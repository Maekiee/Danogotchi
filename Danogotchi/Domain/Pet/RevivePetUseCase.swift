import Foundation

@MainActor
protocol RevivePetUseCase: Sendable {
    /// 사망 상태에서만 HP·돌봄 수치 복구, 펫이 없으면 nil
    func execute() throws -> PetActionResult?
}

final class DefaultRevivePetUseCase: RevivePetUseCase {
    private let petRepository: PetRepository
    private let analytics: AnalyticsTracking
    private let now: () -> Date

    init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// 복구와 페널티를 한 번에 저장
    func execute() throws -> PetActionResult? {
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

        return PetActionResult(info: PetDisplayInfo(pet: settled), rejection: rejection)
    }
}
