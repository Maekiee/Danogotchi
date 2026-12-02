import Foundation

struct Pet {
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

/// 레벨 요구량은 표로 고정돼 있고 Lv.7이 마지막이다.
/// 레벨업은 자동으로 처리하지 않으므로 여기서는 조건 판정까지만 한다.
extension Pet {

    /// 마지막 레벨. 여기 도달하면 더 올릴 수 없다.
    static let maxLevel = 7

    /// index = 현재 레벨. `[0]`이 0→1, 마지막이 6→7이다.
    private static let levelRequirements = [1_000, 2_105, 3_347, 5_063, 7_423, 10_639, 36_189]

    /// 다음 레벨까지 필요한 경험치. 최고 레벨은 다음이 없어 마지막 요구량을 그대로 돌려준다
    /// — 부활 페널티 기준으로만 쓰인다.
    static func requiredExperience(level: Int) -> Int {
        levelRequirements[min(max(0, level), levelRequirements.count - 1)]
    }

    var isMaxLevel: Bool {
        level >= Self.maxLevel
    }

    /// 게이지 진행률. 최고 레벨은 더 채울 곳이 없으므로 항상 가득 찬 것으로 본다.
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

    /// 부활 시 현재 레벨 요구 경험치의 이 비율을 차감한다
    static let revivePenaltyRate = 0.1

    /// 사망 상태에서만 HP·돌봄 수치를 복구하고 경험치 페널티를 매긴다.
    /// 중복 요청은 첫 저장 뒤 `hp > 0`이 되어 `.alive`로 걸러지므로 추가 차감이 없다.
    func revived(now: Date) -> PetReviveResult {
        var pet = self
        pet.state = state.settled(now: now)
        guard pet.isDead else { return .alive(pet) }

        pet.state = pet.state.restored()
        pet.applyRevivePenalty()
        return .success(pet)
    }

    /// 현재 레벨에서 모은 경험치가 있으면 요구량의 10%를 깎고, 없으면 레벨을 한 단계 내린다.
    private mutating func applyRevivePenalty() {
        guard experience > 0 else {
            guard level > 0 else { return }
            level -= 1
            // 내려간 레벨의 경험치는 복원하지 않는다 — 레벨 간 이월이 없는 것과 같은 이유다
            experience = 0
            return
        }
        let required = Self.requiredExperience(level: level)
        let penalty = Int(Double(required) * Self.revivePenaltyRate)
        experience = max(0, experience - penalty)
    }
}
