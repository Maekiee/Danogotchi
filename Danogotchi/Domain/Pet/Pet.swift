import Foundation

public struct Pet: Equatable, Sendable {
    public let id: UUID
    public let type: PetType
    public let name: String
    public var level: Int
    public var experience: Int
    public var state: PetState
    public let createAt: Date

    public init(id: UUID, type: PetType, name: String, level: Int, experience: Int, state: PetState, createAt: Date) {
        self.id = id
        self.type = type
        self.name = name
        self.level = level
        self.experience = experience
        self.state = state
        self.createAt = createAt
    }

    public var isDead: Bool { state.isDead }

    /// 지금까지 지난 시간을 반영한 펫
    func settled(now: Date) -> Self {
        var pet = self
        pet.state = state.settled(now: now)
        return pet
    }
}

// MARK: - 생성

extension Pet {
    /// 온보딩에서 만드는 첫 상태
    public static func newborn(id: UUID, type: PetType, name: String, now: Date) -> Pet {
        Pet(
            id: id,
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
    }
}

// MARK: - 이름

extension Pet {
    public static let maxNameLength = 10

    /// 앞뒤 공백을 뺀 이름, 비었거나 너무 길면 nil
    public static func validName(_ name: String) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || isNameTooLong(name) ? nil : name
    }

    /// 앞뒤 공백을 뺀 이름이 최대 길이를 넘는지 확인
    public static func isNameTooLong(_ name: String) -> Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).count > maxNameLength
    }
}

// MARK: - 레벨

/// 레벨별 요구 경험치와 레벨업 조건 판정
extension Pet {
    public static let maxLevel = 7

    private static let levelRequirements = [1000, 2105, 3347, 5063, 7423, 10639, 36189]

    /// 다음 레벨까지 필요한 경험치, 최고 레벨은 마지막 요구량 반환
    public static func requiredExperience(level: Int) -> Int {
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
        !isDead && !isMaxLevel && experience >= Self.requiredExperience(level: level)
    }

    /// 정산 후 조건을 채웠을 때만 승급, 경험치 0으로 초기화
    func leveledUp(now: Date) -> Pet {
        var pet = settled(now: now)
        guard pet.canLevelUp else { return pet }

        pet.level += 1
        pet.experience = 0
        return pet
    }

    /// 정산 후 요구 경험치와 무관하게 레벨 변경, 0...최고 레벨
    func adjustedLevel(by delta: Int, now: Date) -> Pet {
        var pet = settled(now: now)
        pet.level = min(max(0, level + delta), Self.maxLevel)
        return pet
    }
}

// MARK: - 부활

extension Pet {
    static let revivePenaltyRate = 0.1

    /// 사망 상태에서만 HP·돌봄 수치 복구, 경험치 페널티 적용
    func revived(now: Date) -> PetReviveResult {
        var pet = settled(now: now)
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
