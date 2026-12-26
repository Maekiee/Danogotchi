import Domain

public enum PetSpriteClip: String, CaseIterable, Sendable {
    case idle
    case sad
    case sleep
    case sick

    public init(mood: PetMood, isDead: Bool) {
        guard !isDead else {
            self = .sleep
            return
        }

        switch mood {
        case .happy, .satisfied, .refreshed:
            self = .idle
        case .hungry, .thirsty, .bored, .unpleasant, .sad:
            self = .sad
        case .depressed:
            self = .sick
        }
    }
}
