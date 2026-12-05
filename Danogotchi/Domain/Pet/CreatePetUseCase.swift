import Foundation

protocol CreatePetUseCase {
    /// 온보딩 펫 생성, 이미 있으면 기존 펫 반환
    func execute(type: PetType, name: String) throws -> Pet?
}

final class DefaultCreatePetUseCase: CreatePetUseCase {
    private let petRepository: PetRepository
    private let now: () -> Date

    init(petRepository: PetRepository, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.now = now
    }

    /// PetState 상수로 초기 수치 설정, 이름 검증은 입력 화면 책임
    func execute(type: PetType, name: String) throws -> Pet? {
        let now = self.now()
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

        return try petRepository.createPet(pet)
    }
}
