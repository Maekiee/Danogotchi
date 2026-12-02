import Foundation

extension PetEntity {
    func toDomain() -> Pet {
        guard let id,
              let name,
              let typeRawValue = type,
              let type = PetType(rawValue: typeRawValue),
              let stateUpdatedAt,
              let createAt else {
            preconditionFailure("PetEntity required property is nil")
        }

        return Pet(
            id: id,
            type: type,
            name: name,
            level: Int(level),
            experience: Int(totalExperience), // CoreData 속성명은 `totalExperience`로 남아 있지만 담긴 값은 현재 레벨 경험치다
            state: PetState(
                satiety: satiety,
                hydration: hydration,
                fun: fun,
                cleanliness: cleanliness,
                hp: hp,
                updatedAt: stateUpdatedAt
            ),
            createAt: createAt
        )
    }

    func apply(_ pet: Pet) {
        id = pet.id
        type = pet.type.rawValue
        name = pet.name
        level = Int64(pet.level)
        totalExperience = Int64(pet.experience)
        satiety = pet.state.satiety
        hydration = pet.state.hydration
        fun = pet.state.fun
        cleanliness = pet.state.cleanliness
        hp = pet.state.hp
        stateUpdatedAt = pet.state.updatedAt
        createAt = pet.createAt
    }
}
