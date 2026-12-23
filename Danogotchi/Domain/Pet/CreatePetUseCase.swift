import Foundation

@MainActor
protocol CreatePetUseCase: Sendable {
    /// 온보딩 펫 생성, 이미 있으면 기존 펫 반환
    func execute(type: PetType, name: String) throws -> Pet
}

struct DefaultCreatePetUseCase: CreatePetUseCase {
    let petRepository: PetRepository
    let analytics: AnalyticsTracking
    let makeID: @Sendable () -> UUID
    let now: @Sendable () -> Date

    func execute(type: PetType, name: String) throws -> Pet {
        let pet = Pet.newborn(id: makeID(), type: type, name: name, now: now())
        let created = try petRepository.createPet(pet)
        if created.id == pet.id {
            analytics.track(.petCreated(type: type))
        }
        return created
    }
}
