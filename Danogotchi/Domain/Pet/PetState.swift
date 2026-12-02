import Foundation

/// 시간에 따라 변하는 펫 수치. 저장된 수치와 `updatedAt` 하나로 시간 경과를 정산하고 기분·하트를 계산한다.
/// 백그라운드 작업이나 상시 타이머 없이 화면 조회·포그라운드 복귀·돌보기·레벨업 시점에만 정산한다.
/// 상태 밸런스 상수는 조정할 때 열 파일이 하나로 유지되도록 전부 여기 모은다.
struct PetState {
    var satiety: Double
    var hydration: Double
    var fun: Double
    var cleanliness: Double
    var hp: Double
    var updatedAt: Date

    var isDead: Bool { hp <= 0 }

    static let maxStat: Double = 100
    static let maxHP: Double = 40
    static let careRecovery: Double = 25
    /// 이 값 이상이면 돌볼 수 없다. 100을 계속 유지하는 플레이를 막는다.
    static let careThreshold: Double = 80
    /// 생성 직후 돌봄 수치. `careThreshold` 미만이라 바로 돌볼 수 있고,
    /// `healthyThreshold` 초과라 기분이 "만족함"이고 HP 회복 조건도 만족한다.
    static let initialStat: Double = 70

    /// 이 값 이하로 내려간 수치 하나당 HP가 깎인다
    static let dangerThreshold: Double = 20
    /// 네 수치가 전부 이 값을 넘을 때만 HP가 회복된다
    static let healthyThreshold: Double = 65
    static let hpRecoveryPerHour: Double = 0.5
    static let hpDamagePerDangerStatPerHour: Double = 0.25

    /// 기분 판정 임계값
    static let depressedThreshold: Double = 45
    static let happyThreshold: Double = 80
    static let refreshedThreshold: Double = 95

    /// 부활 시 돌봄 수치를 여기까지 끌어올린다. HP가 변하지 않는 구간이라 돌볼 여유가 생긴다.
    static let reviveFloor: Double = 50

    static func hourlyDecay(_ stat: PetCareStat) -> Double {
        switch stat {
        case .satiety:
            return 0.8
        case .hydration:
            return 1.0
        case .fun:
            return 0.6
        case .cleanliness:
            return 0.4
        }
    }
}

// MARK: - 정산

extension PetState {

    /// 모든 액션이 가장 먼저 부르는 정산 진입점. 돌봄 수치와 HP를 같은 경과 구간으로 한 번에 처리한다.
    func settled(now: Date) -> PetState {
        var settled = self
        settled.updatedAt = now

        let elapsedHours = now.timeIntervalSince(updatedAt) / 3600
        // 기기 시각을 미래로 옮겼다 원복한 경우. 타임스탬프만 현재로 재동기화한다 —
        // 되돌리지 않으면 그 미래 시점까지 상태가 완전히 얼어붙는다.
        guard elapsedHours > 0 else { return settled }

        // 사망 후에는 자동 회복하지 않는다. 부활만 HP를 복구한다.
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

    /// 각 수치가 임계값을 통과한 시각으로 구간을 쪼개 회복·정지·감소를 시간순으로 적용한다.
    /// 조회 시점의 최종 수치 하나로 전체 경과시간을 소급 계산하면 회복 구간이 감소로 뒤집힌다.
    private func settledHP(elapsedHours: Double) -> Double {
        var result = hp
        let points = boundaries(elapsedHours: elapsedHours)

        for (start, end) in zip(points, points.dropFirst()) {
            // 구간 안에서는 어떤 수치도 임계값을 넘지 않으므로 중간값으로 변화율을 정할 수 있다
            let rate = hpChangePerHour(at: (start + end) / 2)
            // 구간마다 제한한다. 전체 회복량과 피해량을 상계한 뒤 마지막에 한 번만 자르면
            // 상한에 막혀 버려질 회복분이 피해를 상쇄해 버린다.
            result = min(Self.maxHP, max(0, result + rate * (end - start)))
            if result <= 0 { return 0 }
        }
        return result
    }

    /// 정산 구간의 경계 — 시작·끝과 각 수치가 `healthyThreshold`·`dangerThreshold`를 통과한 시각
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

    /// 정산된 수치에서 매번 계산한다. 판정 순서가 곧 우선순위라 재배열하면 결과가 달라진다.
    /// 사망 여부와 위험 상태는 반영하지 않는다 — 사망 UI와 위험 표시가 따로 알린다.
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
        // 위 규칙이 이미 네 수치 모두 healthyThreshold 초과를 보장하므로 나머지 수치의 하한은 두지 않는다
        if cleanliness >= Self.refreshedThreshold { return .refreshed }
        return .satisfied
    }
}

// MARK: - 돌보기

extension PetState {

    /// 먼저 정산한 뒤 대상 수치만 올린다.
    /// 어느 결과든 정산된 상태를 돌려주므로 호출부는 항상 저장한다 — 저장하지 않으면 경과 시간이 유실된다.
    func cared(_ stat: PetCareStat, now: Date) -> PetCareResult {
        var state = settled(now: now)

        if state.isDead { return .dead(state) }
        if state[keyPath: stat.keyPath] >= Self.careThreshold { return .alreadyFull(state) }

        state[keyPath: stat.keyPath] = min(Self.maxStat, state[keyPath: stat.keyPath] + Self.careRecovery)
        return .success(state)
    }
}

// MARK: - 부활

extension PetState {

    /// HP를 채우고 돌봄 수치를 `reviveFloor`까지 끌어올린다. 사망 판정과 경험치 페널티는 `Pet.revived`가 맡는다.
    func restored() -> PetState {
        var restored = self
        restored.hp = Self.maxHP
        // 사망 시점 수치를 그대로 두면 네 수치가 전부 바닥이라 부활 직후 다시 깎여 재사망만 반복된다
        for stat in PetCareStat.allCases {
            restored[keyPath: stat.keyPath] = max(Self.reviveFloor, restored[keyPath: stat.keyPath])
        }
        return restored
    }
}

// MARK: - 하트

/// HP를 하트 표시로 옮기는 계산. 저장하지 않고 `hp` 하나에서 파생한다.
extension PetState {

    static let unitsPerHeart = 4

    /// maxHP 40 ÷ 4 = 10개. maxHP가 바뀌면 하트 수도 따라간다.
    static var heartCount: Int {
        Int(maxHP) / unitsPerHeart
    }

    /// 항상 `heartCount`개를 돌려준다. 뒤쪽 `.empty`는 HP 단계가 아니라 빈 배경 슬롯이다.
    var hearts: [PetHeartFill] {
        // `0 < hp < 1`에서도 1칸을 남긴다 — 하트가 전부 사라지는 건 `hp == 0`뿐이다.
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
