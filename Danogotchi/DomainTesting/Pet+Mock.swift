#if DEBUG
    import Domain
    import Foundation

    extension Pet {
        public static let mock = Pet(
            id: UUID(),
            type: .sprout,
            name: "다노",
            level: 1,
            experience: 500,
            state: PetState(
                satiety: 70, hydration: 15, fun: 90, cleanliness: 50, hp: 26,
                updatedAt: Date(timeIntervalSince1970: 1_700_000_000)
            ),
            createAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }
#endif
