import Foundation

/// 펫과 현재 수치로 판정한 상태
struct PetStatus: Equatable {
    let pet: Pet
    let mood: PetMood
    let progress: Double
    let canLevelUp: Bool
    let isMaxLevel: Bool
    let hearts: [PetHeartFill]

    var progressPercent: Int { Int(progress * 100) }
}

extension PetStatus {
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
