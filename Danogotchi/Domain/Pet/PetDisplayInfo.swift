import Foundation

struct PetDisplayInfo: Equatable {
    let pet: Pet
    let mood: PetMood
    let progress: Double
    let canLevelUp: Bool
    let isMaxLevel: Bool
    let hearts: [PetHeartFill]
}

extension PetDisplayInfo {
    init(pet: Pet) {
        self.init(
            pet: pet,
            mood: pet.state.mood,
            progress: pet.levelProgress,
            canLevelUp: pet.canLevelUp,
            isMaxLevel: pet.isMaxLevel,
            hearts: pet.state.hearts
        )
    }
}
