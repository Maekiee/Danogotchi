import Foundation

@MainActor
protocol CreatePetUseCase: Sendable {
    /// 온보딩 펫 생성, 이미 있으면 기존 펫 반환
    func execute(type: PetType, name: String) throws -> Pet?
}

final class DefaultCreatePetUseCase: CreatePetUseCase {
    private let petRepository: PetRepository
    private let analytics: AnalyticsTracking
    private let now: () -> Date

    init(petRepository: PetRepository, analytics: AnalyticsTracking, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.analytics = analytics
        self.now = now
    }

    /// PetState 상수로 초기 수치 설정, 이름 검증은 입력 화면 책임
    func execute(type: PetType, name: String) throws -> Pet? {
        let now = now()
        let pet = Pet(
            id: UUID(),
            type: type,
            name: name,
            level: 0,
            experience: 0,
            state: PetState(
                satiety: PetState.initialStat,
                hydration: PetState.initialStat,
                fun: PetState.initialStat,
                cleanliness: PetState.initialStat,
                hp: PetState.maxHP,
                updatedAt: now
            ),
            createAt: now
        )

        let created = try petRepository.createPet(pet)
        // 이미 펫이 있으면 기존 펫이 돌아오므로 새로 만든 경우만 기록
        if created?.id == pet.id {
            analytics.track(.petCreated(type: type))
        }
        return created
    }
}
