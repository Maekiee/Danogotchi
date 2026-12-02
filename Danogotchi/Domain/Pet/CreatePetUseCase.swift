import Foundation

protocol CreatePetUseCase {
    /// 온보딩에서 펫을 만든다. 이미 있으면 만들지 않고 기존 펫을 돌려준다. 저장 실패는 오류로 전달한다.
    func execute(type: PetType, name: String) throws -> Pet?
}

final class DefaultCreatePetUseCase: CreatePetUseCase {
    private let petRepository: PetRepository
    private let now: () -> Date

    init(petRepository: PetRepository, now: @escaping () -> Date = Date.init) {
        self.petRepository = petRepository
        self.now = now
    }

    /// 초기 수치는 `PetState` 상수에서 가져와 Repository가 밸런스값을 모르게 한다.
    /// 이름 공백 제거·길이 검증은 입력 화면의 책임이라 여기서 하지 않는다.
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
