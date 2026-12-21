import Foundation

struct Pet: Equatable {
    let id: UUID
    let type: PetType
    let name: String
    var level: Int
    var experience: Int
    var state: PetState
    let createAt: Date
    var isDead: Bool { state.isDead }
}

// MARK: - 레벨

/// 레벨별 요구 경험치와 레벨업 조건 판정
extension Pet {
    static let maxLevel = 7

    private static let levelRequirements = [1000, 2105, 3347, 5063, 7423, 10639, 36189]

    /// 다음 레벨까지 필요한 경험치, 최고 레벨은 마지막 요구량 반환
    static func requiredExperience(level: Int) -> Int {
        levelRequirements[min(max(0, level), levelRequirements.count - 1)]
    }

    var isMaxLevel: Bool {
        level >= Self.maxLevel
    }

    var levelProgress: Double {
        guard !isMaxLevel else { return 1 }
        return min(1, Double(experience) / Double(Self.requiredExperience(level: level)))
    }

    var canLevelUp: Bool {
        !isMaxLevel && experience >= Self.requiredExperience(level: level)
    }
}

// MARK: - 부활

extension Pet {
    static let revivePenaltyRate = 0.1

    /// 사망 상태에서만 HP·돌봄 수치 복구, 경험치 페널티 적용
    func revived(now: Date) -> PetReviveResult {
        var pet = self
        pet.state = state.settled(now: now)
        guard pet.isDead else { return .alive(pet) }

        pet.state = pet.state.restored()
        pet.applyRevivePenalty()
        return .success(pet)
    }

    /// 요구량의 10% 경험치 차감, 경험치가 없으면 레벨 1 감소
    private mutating func applyRevivePenalty() {
        guard experience > 0 else {
            guard level > 0 else { return }
            level -= 1
            experience = 0
            return
        }
        let required = Self.requiredExperience(level: level)
        let penalty = Int(Double(required) * Self.revivePenaltyRate)
        experience = max(0, experience - penalty)
    }
}
