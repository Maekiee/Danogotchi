import Foundation

/// 펫과 현재 수치로 판정한 상태
public struct PetStatus: Equatable, Sendable {
    public let pet: Pet

    public init(pet: Pet) {
        self.pet = pet
    }

    public var mood: PetMood { pet.state.mood }
    public var progress: Double { pet.levelProgress }
    public var progressPercent: Int { Int(progress * 100) }
    public var canLevelUp: Bool { pet.canLevelUp }
    public var isMaxLevel: Bool { pet.isMaxLevel }
    public var hearts: [PetHeartFill] { pet.state.hearts }
}
