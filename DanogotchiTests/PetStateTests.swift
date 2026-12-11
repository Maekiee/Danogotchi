@testable import Danogotchi
import Foundation
import Testing

final class PetStateTests {
    // MARK: - 돌봄 수치 감소

    @Test("경과시간이 0이면 수치가 변하지 않는다") func zeroElapsedTimeLeavesStatsUnchanged() {
        let settled = makeState().settled(now: testBase)
        #expect(abs(settled.satiety - 100) <= 0.001)
        #expect(abs(settled.hp - PetState.maxHP) <= 0.001)
    }

    @Test("수치는 시간당 감소율만큼 줄어든다") func statsDecreaseByHourlyDecayRate() {
        let settled = makeState().settled(now: hoursLater(1))
        #expect(abs(settled.satiety - 99.2) <= 0.001)
        #expect(abs(settled.hydration - 99.0) <= 0.001)
        #expect(abs(settled.fun - 99.4) <= 0.001)
        #expect(abs(settled.cleanliness - 99.6) <= 0.001)
    }

    @Test("수치는 0 아래로 내려가지 않는다") func statsDoNotGoBelowZero() {
        let settled = makeState().settled(now: hoursLater(1000))
        for stat in PetCareStat.allCases {
            #expect(abs(settled[keyPath: stat.keyPath] - 0) <= 0.001, Comment(rawValue: stat.title))
        }
    }

    @Test("현재시각이 과거면 수치는 그대로 두고 타임스탬프만 재동기화한다") func pastNowKeepsStatsAndOnlyResyncsTimestamp() {
        let state = makeState(satiety: 50, hp: 30)
        let past = testBase.addingTimeInterval(-10 * 3600)

        let settled = state.settled(now: past)

        #expect(abs(settled.satiety - 50) <= 0.001)
        #expect(abs(settled.hp - 30) <= 0.001)
        // 되돌리지 않으면 미래 시점까지 상태가 얼어붙는다
        #expect(settled.updatedAt == past)
    }

    // MARK: - HP 정산

    @Test("무돌봄 HP 곡선") func hpCurveWithoutCare() {
        let expected: [(hours: Double, hp: Double)] = [
            (24, 40), (48, 40), (72, 40), (80, 40),
            (84, 39), (96, 36), (100, 35), (400.0 / 3, 18.3333)
        ]
        for (hours, hp) in expected {
            let settled = makeState().settled(now: hoursLater(hours))
            #expect(abs(settled.hp - hp) <= 0.001, "\(hours)시간")
        }
    }

    @Test("사망 경계는 157시간 46분 40초") func deathBoundaryIs157h46m40s() {
        #expect(!makeState().settled(now: hoursLater(157.7)).isDead)
        #expect(makeState().settled(now: hoursLater(157.78)).isDead)
        // 경계 정확값에서는 Double 누적 오차가 남을 수 있어 0 근사만 확인한다
        #expect(abs((makeState().settled(now: hoursLater(1420.0 / 9)).hp) - 0) <= 1e-9)
    }

    @Test("한 번 정산과 나눠 정산한 결과가 같다") func settlingOnceEqualsSettlingInSteps() {
        let once = makeState().settled(now: hoursLater(96))

        var stepwise = makeState()
        for step in 1...4 {
            stepwise = stepwise.settled(now: hoursLater(Double(step) * 24))
        }

        #expect(abs(once.hp - 36) <= 0.001)
        #expect(abs(stepwise.hp - once.hp) <= 0.001)
        #expect(abs(stepwise.satiety - once.satiety) <= 0.001)
    }

    @Test("네 수치가 모두 65 초과면 HP를 회복한다") func hpRecoversWhenAllFourStatsAbove65() {
        let settled = makeState(hp: 30).settled(now: hoursLater(10))
        #expect(abs(settled.hp - 35) <= 0.001)
    }

    @Test("HP는 40을 넘지 않는다") func hpDoesNotExceed40() {
        let settled = makeState(hp: 39).settled(now: hoursLater(10))
        #expect(abs(settled.hp - PetState.maxHP) <= 0.001)
    }

    @Test("최저수치가 20 초과 65 이하면 HP가 변하지 않는다") func hpUnchangedWhenLowestStatIsBetween20And65() {
        let state = makeState(satiety: 60, hydration: 60, fun: 60, cleanliness: 60, hp: 20)
        let settled = state.settled(now: hoursLater(10))
        #expect(abs(settled.hp - 20) <= 0.001)
    }

    @Test("위험수치 개수만큼 HP가 깎인다") func hpDropsByNumberOfDangerStats() {
        // 위험 1개 → 4시간에 1칸
        let one = makeState(satiety: 60, hydration: 20, fun: 60, cleanliness: 60).settled(now: hoursLater(4))
        #expect(abs(one.hp - 39) <= 0.001)

        // 위험 2개 → 2시간에 1칸
        let two = makeState(satiety: 20, hydration: 20, fun: 60, cleanliness: 60).settled(now: hoursLater(2))
        #expect(abs(two.hp - 39) <= 0.001)

        // 위험 3개
        let three = makeState(satiety: 20, hydration: 20, fun: 20, cleanliness: 60).settled(now: hoursLater(4))
        #expect(abs(three.hp - 37) <= 0.001)
    }

    @Test("한 경과구간 안에서 임계값을 통과하면 구간별로 적용한다") func crossingThresholdWithinOneIntervalAppliesPerSegment() {
        let state = makeState(hydration: 66, hp: 30)
        let settled = state.settled(now: hoursLater(50))
        #expect(abs(settled.hp - 29.5) <= 0.001)
    }

    @Test("회복분은 상한에 막히고 이후 피해만 남는다") func recoveryIsCappedAndOnlyLaterDamageRemains() {
        let state = makeState(hydration: 66, hp: 40)
        let settled = state.settled(now: hoursLater(50))
        #expect(abs(settled.hp - 39) <= 0.001)
    }

    @Test("사망한 펫은 HP가 회복되지 않는다") func deadPetDoesNotRecoverHP() {
        let settled = makeState(hp: 0).settled(now: hoursLater(10))
        #expect(settled.isDead)
        #expect(abs(settled.hp - 0) <= 0.001)
        #expect(abs(settled.satiety - 92) <= 0.001)
    }

    @Test("매일 네 돌보기를 하면 7일 뒤에도 HP가 유지된다") func dailyFourCaresKeepHPAfterSevenDays() {
        var state = makeState()
        for day in 1...7 {
            let now = hoursLater(Double(day) * 24)
            for stat in PetCareStat.allCases {
                state = stateAfterCare(state, stat, now)
            }
        }
        #expect(abs(state.hp - PetState.maxHP) <= 0.001)
        #expect(!state.isDead)
    }

    // MARK: - 기분

    @Test("무돌봄 기분 전이") func moodTransitionsWithoutCare() {
        let expected: [(hours: Double, mood: PetMood)] = [
            (0, .happy), (19.99, .happy), (20, .happy), (20.01, .satisfied),
            (34.99, .satisfied), (35, .thirsty),
            (43.74, .thirsty), (43.75, .sad),
            (68.74, .sad), (68.75, .depressed)
        ]
        for (hours, mood) in expected {
            let settled = makeState().settled(now: hoursLater(hours))
            #expect(settled.mood == mood, "\(hours)시간")
        }
    }

    @Test("자연방치 중에는 상쾌함이 나타나지 않는다") func refreshedMoodDoesNotAppearWhileNeglected() {
        for step in 0...400 {
            let settled = makeState().settled(now: hoursLater(Double(step) * 0.5))
            #expect(settled.mood != .refreshed, "\(Double(step) * 0.5)시간")
        }
    }

    @Test("청결을 높이면 상쾌함이 나타난다") func raisingCleanlinessShowsRefreshedMood() {
        let state = makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 100)
        #expect(state.mood == .refreshed)
    }

    @Test("기분 경계값") func moodBoundaryValues() {
        #expect(makeState(satiety: 45, hydration: 45).mood == .depressed)
        #expect(makeState(satiety: 45, hydration: 46).mood == .sad)
        #expect(makeState(satiety: 65).mood == .hungry)
        #expect(makeState(satiety: 66, cleanliness: 90).mood == .satisfied)
        #expect(makeState(satiety: 80, hydration: 80, fun: 80, cleanliness: 80).mood == .happy)
        #expect(makeState(satiety: 79, hydration: 80, fun: 80, cleanliness: 80).mood == .satisfied)
        #expect(makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 95).mood == .refreshed)
        #expect(makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 94).mood == .satisfied)
    }

    @Test("한 수치만 저하되면 그 수치의 기분이 된다") func singleLowStatSetsItsMood() {
        #expect(makeState(satiety: 60).mood == .hungry)
        #expect(makeState(hydration: 60).mood == .thirsty)
        #expect(makeState(fun: 60).mood == .bored)
        #expect(makeState(cleanliness: 60).mood == .unpleasant)
    }

    @Test("위험상태여도 기분은 한 수치 저하 수준에 머무른다") func moodStaysAtSingleLowLevelEvenInDanger() {
        #expect(makeState(satiety: 5).mood == .hungry)
    }

    // MARK: - 돌보기

    @Test("돌보기는 정산 후 대상 수치를 25 올린다") func careRaisesTargetStatBy25AfterSettling() {
        guard case let .success(state) = makeState(satiety: 50).cared(.satiety, now: hoursLater(10)) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(abs(state.satiety - 67) <= 0.001)
        #expect(abs(state.hydration - 90) <= 0.001)
    }

    @Test("돌보기는 100을 넘지 않는다") func careDoesNotExceed100() {
        guard case let .success(state) = makeState(satiety: 79).cared(.satiety, now: hoursLater(1)) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(abs(state.satiety - PetState.maxStat) <= 0.001)
    }

    @Test("이미 80 이상이면 안내하되 정산 결과는 저장한다") func careAt80OrMoreNotifiesButSavesSettlement() {
        let past = testBase.addingTimeInterval(-3600)
        let state = makeState(satiety: PetState.careThreshold)
        guard case let .alreadyFull(cared) = state.cared(.satiety, now: past) else {
            Issue.record("alreadyFull이어야 한다")
            return
        }
        #expect(abs(cared.satiety - PetState.careThreshold) <= 0.001)
        #expect(cared.updatedAt == past)
    }

    @Test("사망한 펫은 돌볼 수 없지만 정산 결과는 저장한다") func deadPetCannotBeCaredForButSettlementIsSaved() {
        guard case let .dead(state) = makeState().cared(.satiety, now: hoursLater(200)) else {
            Issue.record("dead여야 한다")
            return
        }
        #expect(abs(state.hp - 0) <= 0.001)
        #expect(abs(state.satiety - 0) <= 0.001)
        #expect(state.updatedAt == hoursLater(200))
    }

    // MARK: - 하트

    private func hearts(_ hp: Double) -> [PetHeartFill] {
        makeState(hp: hp).hearts
    }

    @Test("하트 개수는 항상 10개다") func heartCountIsAlways10() {
        #expect(PetState.heartCount == 10)

        for hp in [40.0, 37, 20, 0.5, 0] {
            #expect(hearts(hp).count == 10, "hp \(hp)")
        }
    }

    @Test("최대 HP는 가득 찬 하트 10개다") func maxHPIsTenFullHearts() {
        #expect(hearts(40) == Array(repeating: .full, count: 10))
    }

    @Test("남은 칸 3·2·1은 각각 2/3·1/2·1/3이다") func remainingCells321AreTwoThirdsHalfAndOneThird() {
        #expect(hearts(39) == (Array(repeating: .full, count: 9) + [.twoThirds]))
        #expect(hearts(38) == (Array(repeating: .full, count: 9) + [.half]))
        #expect(hearts(37) == (Array(repeating: .full, count: 9) + [.oneThird]))
    }

    @Test("남은 칸이 0이면 부분 하트가 없다") func noPartialHeartWhenNoCellsRemain() {
        #expect(hearts(36) == (Array(repeating: .full, count: 9) + [.empty]))
    }

    @Test("HP가 1 미만이어도 최소 1/3 하트 하나가 남는다") func hpBelowOneStillLeavesOneThirdHeart() {
        #expect(hearts(0.5) == ([.oneThird] + Array(repeating: .empty, count: 9)))
    }

    @Test("HP가 0이면 하트가 모두 소멸한다") func zeroHPRemovesAllHearts() {
        #expect(hearts(0) == Array(repeating: .empty, count: 10))
    }

    @Test("소수점은 버림한다") func fractionsAreTruncated() {
        // 37.9는 37칸과 같다 — 칸이 차오르는 건 정수 경계에서만이다
        #expect(hearts(37.9) == hearts(37))
    }
}
