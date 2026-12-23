import Foundation

/// 펫과 현재 수치로 판정한 상태
struct PetStatus: Equatable {
    let pet: Pet

    var mood: PetMood { pet.state.mood }
    var progress: Double { pet.levelProgress }
    var progressPercent: Int { Int(progress * 100) }
    var canLevelUp: Bool { pet.canLevelUp }
    var isMaxLevel: Bool { pet.isMaxLevel }
    var hearts: [PetHeartFill] { pet.state.hearts }
}
