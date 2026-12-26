import Foundation

/// 시간에 따라 변하는 펫 수치와 밸런스 상수
public struct PetState: Equatable, Sendable {
    public var satiety: Double
    public var hydration: Double
    public var fun: Double
    public var cleanliness: Double
    public var hp: Double
    public var updatedAt: Date

    public init(satiety: Double, hydration: Double, fun: Double, cleanliness: Double, hp: Double, updatedAt: Date) {
        self.satiety = satiety
        self.hydration = hydration
        self.fun = fun
        self.cleanliness = cleanliness
        self.hp = hp
        self.updatedAt = updatedAt
    }

    public var isDead: Bool { hp <= 0 }

    public static let maxStat: Double = 100
    public static let maxHP: Double = 40
    static let careRecovery: Double = 25
    static let careThreshold: Double = 80
    static let initialStat: Double = 70

    static let dangerThreshold: Double = 20
    static let healthyThreshold: Double = 65
    static let hpRecoveryPerHour: Double = 0.5
    static let hpDamagePerDangerStatPerHour: Double = 0.25

    static let depressedThreshold: Double = 45
    static let happyThreshold: Double = 80
    static let refreshedThreshold: Double = 95

    static let reviveFloor: Double = 50

    static func hourlyDecay(_ stat: PetCareStat) -> Double {
        switch stat {
        case .satiety:
            0.8
        case .hydration:
            1.0
        case .fun:
            0.6
        case .cleanliness:
            0.4
        }
    }
}

// MARK: - 정산

extension PetState {
    /// 경과 시간만큼 돌봄 수치와 HP 정산, 모든 액션에서 먼저 호출
    public func settled(now: Date) -> PetState {
        var settled = self
        settled.updatedAt = now

        let elapsedHours = now.timeIntervalSince(updatedAt) / 3600
        guard elapsedHours > 0 else { return settled }

        if !isDead {
            settled.hp = settledHP(elapsedHours: elapsedHours)
        }
        for stat in PetCareStat.allCases {
            settled[keyPath: stat.keyPath] = decayed(stat, elapsedHours)
        }
        return settled
    }

    private func decayed(_ stat: PetCareStat, _ hours: Double) -> Double {
        max(0, self[keyPath: stat.keyPath] - hours * Self.hourlyDecay(stat))
    }

    /// 임계값 통과 시각으로 구간을 나눠 HP 변화를 시간순 적용
    private func settledHP(elapsedHours: Double) -> Double {
        var result = hp
        let points = boundaries(elapsedHours: elapsedHours)

        for (start, end) in zip(points, points.dropFirst()) {
            let rate = hpChangePerHour(at: (start + end) / 2)
            result = min(Self.maxHP, max(0, result + rate * (end - start)))
            if result <= 0 { return 0 }
        }
        return result
    }

    /// 정산 구간 경계, 시작·끝과 각 수치의 임계값 통과 시각
    private func boundaries(elapsedHours: Double) -> [Double] {
        var points: Set<Double> = [0, elapsedHours]
        for stat in PetCareStat.allCases {
            let saved = self[keyPath: stat.keyPath]
            for threshold in [Self.healthyThreshold, Self.dangerThreshold] where saved > threshold {
                let crossed = (saved - threshold) / Self.hourlyDecay(stat)
                if crossed > 0, crossed < elapsedHours { points.insert(crossed) }
            }
        }
        return points.sorted()
    }

    private func hpChangePerHour(at hours: Double) -> Double {
        let values = PetCareStat.allCases.map { decayed($0, hours) }
        let dangerCount = values.filter { $0 <= Self.dangerThreshold }.count

        if dangerCount > 0 {
            return -Self.hpDamagePerDangerStatPerHour * Double(dangerCount)
        }
        if values.allSatisfy({ $0 > Self.healthyThreshold }) {
            return Self.hpRecoveryPerHour
        }
        return 0
    }
}

// MARK: - 기분

extension PetState {
    var mood: PetMood {
        let values = PetCareStat.allCases.map { (stat: $0, value: self[keyPath: $0.keyPath]) }
        let low = values.filter { $0.value <= Self.healthyThreshold }

        if values.filter({ $0.value <= Self.depressedThreshold }).count >= 2 { return .depressed }
        if low.count >= 2 { return .sad }
        if low.count == 1 {
            switch low[0].stat {
            case .satiety:
                return .hungry
            case .hydration:
                return .thirsty
            case .fun:
                return .bored
            case .cleanliness:
                return .unpleasant
            }
        }
        if values.allSatisfy({ $0.value >= Self.happyThreshold }) { return .happy }
        if cleanliness >= Self.refreshedThreshold { return .refreshed }
        return .satisfied
    }
}

// MARK: - 돌보기

extension PetState {
    /// HP가 줄기 시작하는 위험 수치인지 판정
    public func isInDanger(_ stat: PetCareStat) -> Bool {
        self[keyPath: stat.keyPath] <= Self.dangerThreshold
    }

    /// 살아 있고 아직 충분하지 않은 수치만 돌볼 수 있음
    public func canCare(_ stat: PetCareStat) -> Bool {
        !isDead && self[keyPath: stat.keyPath] < Self.careThreshold
    }

    /// 정산 후 대상 수치 회복, 결과와 무관하게 저장 필요
    func cared(_ stat: PetCareStat, now: Date) -> PetCareResult {
        var state = settled(now: now)
        guard state.canCare(stat) else { return state.isDead ? .dead(state) : .alreadyFull(state) }

        state[keyPath: stat.keyPath] = min(Self.maxStat, state[keyPath: stat.keyPath] + Self.careRecovery)
        return .success(state)
    }
}

// MARK: - 부활

extension PetState {
    /// HP 회복, 돌봄 수치를 reviveFloor까지 회복
    func restored() -> PetState {
        var restored = self
        restored.hp = Self.maxHP
        for stat in PetCareStat.allCases {
            restored[keyPath: stat.keyPath] = max(Self.reviveFloor, restored[keyPath: stat.keyPath])
        }
        return restored
    }
}

// MARK: - 하트

/// HP 기반 하트 표시 계산
extension PetState {
    static let unitsPerHeart = 4

    public static var heartCount: Int {
        Int(maxHP) / unitsPerHeart
    }

    var hearts: [PetHeartFill] {
        let units = hp <= 0 ? 0 : max(1, Int(floor(hp)))
        let fullCount = units / Self.unitsPerHeart
        let remainder = units % Self.unitsPerHeart

        return (0..<Self.heartCount).map { index in
            if index < fullCount { return .full }
            guard index == fullCount else { return .empty }

            switch remainder {
            case 3: return .twoThirds
            case 2: return .half
            case 1: return .oneThird
            default: return .empty
            }
        }
    }
}
