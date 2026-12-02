import XCTest
@testable import Danogotchi

final class PetStateTests: XCTestCase {

    // MARK: - 돌봄 수치 감소

    func test_경과시간이_0이면_수치가_변하지_않는다() {
        let settled = makeState().settled(now: testBase)
        XCTAssertEqual(settled.satiety, 100, accuracy: 0.001)
        XCTAssertEqual(settled.hp, PetState.maxHP, accuracy: 0.001)
    }

    func test_수치는_시간당_감소율만큼_줄어든다() {
        let settled = makeState().settled(now: hoursLater(1))
        XCTAssertEqual(settled.satiety, 99.2, accuracy: 0.001)
        XCTAssertEqual(settled.hydration, 99.0, accuracy: 0.001)
        XCTAssertEqual(settled.fun, 99.4, accuracy: 0.001)
        XCTAssertEqual(settled.cleanliness, 99.6, accuracy: 0.001)
    }

    func test_수치는_0_아래로_내려가지_않는다() {
        let settled = makeState().settled(now: hoursLater(1000))
        for stat in PetCareStat.allCases {
            XCTAssertEqual(settled[keyPath: stat.keyPath], 0, accuracy: 0.001, stat.title)
        }
    }

    func test_현재시각이_과거면_수치는_그대로_두고_타임스탬프만_재동기화한다() {
        let state = makeState(satiety: 50, hp: 30)
        let past = testBase.addingTimeInterval(-10 * 3600)

        let settled = state.settled(now: past)

        XCTAssertEqual(settled.satiety, 50, accuracy: 0.001)
        XCTAssertEqual(settled.hp, 30, accuracy: 0.001)
        // 되돌리지 않으면 미래 시점까지 상태가 얼어붙는다
        XCTAssertEqual(settled.updatedAt, past)
    }

    // MARK: - HP 정산

    func test_무돌봄_HP_곡선() {
        let expected: [(hours: Double, hp: Double)] = [
            (24, 40), (48, 40), (72, 40), (80, 40),
            (84, 39), (96, 36), (100, 35), (400.0 / 3, 18.3333)
        ]
        for (hours, hp) in expected {
            let settled = makeState().settled(now: hoursLater(hours))
            XCTAssertEqual(settled.hp, hp, accuracy: 0.001, "\(hours)시간")
        }
    }

    func test_사망_경계는_157시간_46분_40초() {
        XCTAssertFalse(makeState().settled(now: hoursLater(157.7)).isDead)
        XCTAssertTrue(makeState().settled(now: hoursLater(157.78)).isDead)
        // 경계 정확값에서는 Double 누적 오차가 남을 수 있어 0 근사만 확인한다
        XCTAssertEqual(makeState().settled(now: hoursLater(1420.0 / 9)).hp, 0, accuracy: 1e-9)
    }

    func test_한_번_정산과_나눠_정산한_결과가_같다() {
        let once = makeState().settled(now: hoursLater(96))

        var stepwise = makeState()
        for step in 1...4 {
            stepwise = stepwise.settled(now: hoursLater(Double(step) * 24))
        }

        XCTAssertEqual(once.hp, 36, accuracy: 0.001)
        XCTAssertEqual(stepwise.hp, once.hp, accuracy: 0.001)
        XCTAssertEqual(stepwise.satiety, once.satiety, accuracy: 0.001)
    }

    func test_네_수치가_모두_65_초과면_HP를_회복한다() {
        let settled = makeState(hp: 30).settled(now: hoursLater(10))
        XCTAssertEqual(settled.hp, 35, accuracy: 0.001)
    }

    func test_HP는_40을_넘지_않는다() {
        let settled = makeState(hp: 39).settled(now: hoursLater(10))
        XCTAssertEqual(settled.hp, PetState.maxHP, accuracy: 0.001)
    }

    func test_최저수치가_20_초과_65_이하면_HP가_변하지_않는다() {
        let state = makeState(satiety: 60, hydration: 60, fun: 60, cleanliness: 60, hp: 20)
        let settled = state.settled(now: hoursLater(10))
        XCTAssertEqual(settled.hp, 20, accuracy: 0.001)
    }

    func test_위험수치_개수만큼_HP가_깎인다() {
        // 위험 1개 → 4시간에 1칸
        let one = makeState(satiety: 60, hydration: 20, fun: 60, cleanliness: 60).settled(now: hoursLater(4))
        XCTAssertEqual(one.hp, 39, accuracy: 0.001)

        // 위험 2개 → 2시간에 1칸
        let two = makeState(satiety: 20, hydration: 20, fun: 60, cleanliness: 60).settled(now: hoursLater(2))
        XCTAssertEqual(two.hp, 39, accuracy: 0.001)

        // 위험 3개
        let three = makeState(satiety: 20, hydration: 20, fun: 20, cleanliness: 60).settled(now: hoursLater(4))
        XCTAssertEqual(three.hp, 37, accuracy: 0.001)
    }

    func test_한_경과구간_안에서_임계값을_통과하면_구간별로_적용한다() {
        let state = makeState(hydration: 66, hp: 30)
        let settled = state.settled(now: hoursLater(50))
        XCTAssertEqual(settled.hp, 29.5, accuracy: 0.001)
    }

    func test_회복분은_상한에_막히고_이후_피해만_남는다() {
        let state = makeState(hydration: 66, hp: 40)
        let settled = state.settled(now: hoursLater(50))
        XCTAssertEqual(settled.hp, 39, accuracy: 0.001)
    }

    func test_사망한_펫은_HP가_회복되지_않는다() {
        let settled = makeState(hp: 0).settled(now: hoursLater(10))
        XCTAssertTrue(settled.isDead)
        XCTAssertEqual(settled.hp, 0, accuracy: 0.001)
        XCTAssertEqual(settled.satiety, 92, accuracy: 0.001)
    }

    func test_매일_네_돌보기를_하면_7일_뒤에도_HP가_유지된다() {
        var state = makeState()
        for day in 1...7 {
            let now = hoursLater(Double(day) * 24)
            for stat in PetCareStat.allCases {
                state = stateAfterCare(state, stat, now)
            }
        }
        XCTAssertEqual(state.hp, PetState.maxHP, accuracy: 0.001)
        XCTAssertFalse(state.isDead)
    }

    // MARK: - 기분

    func test_무돌봄_기분_전이() {
        let expected: [(hours: Double, mood: PetMood)] = [
            (0, .happy), (19.99, .happy), (20, .happy), (20.01, .satisfied),
            (34.99, .satisfied), (35, .thirsty),
            (43.74, .thirsty), (43.75, .sad),
            (68.74, .sad), (68.75, .depressed)
        ]
        for (hours, mood) in expected {
            let settled = makeState().settled(now: hoursLater(hours))
            XCTAssertEqual(settled.mood, mood, "\(hours)시간")
        }
    }

    func test_자연방치_중에는_상쾌함이_나타나지_않는다() {
        for step in 0...400 {
            let settled = makeState().settled(now: hoursLater(Double(step) * 0.5))
            XCTAssertNotEqual(settled.mood, .refreshed, "\(Double(step) * 0.5)시간")
        }
    }

    func test_청결을_높이면_상쾌함이_나타난다() {
        let state = makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 100)
        XCTAssertEqual(state.mood, .refreshed)
    }

    func test_기분_경계값() {
        XCTAssertEqual(makeState(satiety: 45, hydration: 45).mood, .depressed)
        XCTAssertEqual(makeState(satiety: 45, hydration: 46).mood, .sad)
        XCTAssertEqual(makeState(satiety: 65).mood, .hungry)
        XCTAssertEqual(makeState(satiety: 66, cleanliness: 90).mood, .satisfied)
        XCTAssertEqual(makeState(satiety: 80, hydration: 80, fun: 80, cleanliness: 80).mood, .happy)
        XCTAssertEqual(makeState(satiety: 79, hydration: 80, fun: 80, cleanliness: 80).mood, .satisfied)
        XCTAssertEqual(makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 95).mood, .refreshed)
        XCTAssertEqual(makeState(satiety: 70, hydration: 70, fun: 70, cleanliness: 94).mood, .satisfied)
    }

    func test_한_수치만_저하되면_그_수치의_기분이_된다() {
        XCTAssertEqual(makeState(satiety: 60).mood, .hungry)
        XCTAssertEqual(makeState(hydration: 60).mood, .thirsty)
        XCTAssertEqual(makeState(fun: 60).mood, .bored)
        XCTAssertEqual(makeState(cleanliness: 60).mood, .unpleasant)
    }

    func test_위험상태여도_기분은_한_수치_저하_수준에_머무른다() {
        XCTAssertEqual(makeState(satiety: 5).mood, .hungry)
    }

    // MARK: - 돌보기

    func test_돌보기는_정산_후_대상_수치를_25_올린다() {
        guard case .success(let state) = makeState(satiety: 50).cared(.satiety, now: hoursLater(10)) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(state.satiety, 67, accuracy: 0.001)
        XCTAssertEqual(state.hydration, 90, accuracy: 0.001)
    }

    func test_돌보기는_100을_넘지_않는다() {
        guard case .success(let state) = makeState(satiety: 79).cared(.satiety, now: hoursLater(1)) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(state.satiety, PetState.maxStat, accuracy: 0.001)
    }

    func test_이미_80_이상이면_안내하되_정산_결과는_저장한다() {
        let past = testBase.addingTimeInterval(-3600)
        let state = makeState(satiety: PetState.careThreshold)
        guard case .alreadyFull(let cared) = state.cared(.satiety, now: past) else {
            return XCTFail("alreadyFull이어야 한다")
        }
        XCTAssertEqual(cared.satiety, PetState.careThreshold, accuracy: 0.001)
        XCTAssertEqual(cared.updatedAt, past)
    }

    func test_사망한_펫은_돌볼_수_없지만_정산_결과는_저장한다() {
        guard case .dead(let state) = makeState().cared(.satiety, now: hoursLater(200)) else {
            return XCTFail("dead여야 한다")
        }
        XCTAssertEqual(state.hp, 0, accuracy: 0.001)
        XCTAssertEqual(state.satiety, 0, accuracy: 0.001)
        XCTAssertEqual(state.updatedAt, hoursLater(200))
    }

    // MARK: - 하트

    private func hearts(_ hp: Double) -> [PetHeartFill] {
        makeState(hp: hp).hearts
    }

    func test_하트_개수는_항상_10개다() {
        XCTAssertEqual(PetState.heartCount, 10)

        for hp in [40.0, 37, 20, 0.5, 0] {
            XCTAssertEqual(hearts(hp).count, 10, "hp \(hp)")
        }
    }

    func test_최대_HP는_가득_찬_하트_10개다() {
        XCTAssertEqual(hearts(40), Array(repeating: .full, count: 10))
    }

    func test_남은_칸_3_2_1은_각각_2over3_1over2_1over3이다() {
        XCTAssertEqual(hearts(39), Array(repeating: .full, count: 9) + [.twoThirds])
        XCTAssertEqual(hearts(38), Array(repeating: .full, count: 9) + [.half])
        XCTAssertEqual(hearts(37), Array(repeating: .full, count: 9) + [.oneThird])
    }

    func test_남은_칸이_0이면_부분_하트가_없다() {
        XCTAssertEqual(hearts(36), Array(repeating: .full, count: 9) + [.empty])
    }

    func test_HP가_1_미만이어도_최소_1over3_하트_하나가_남는다() {
        XCTAssertEqual(hearts(0.5), [.oneThird] + Array(repeating: .empty, count: 9))
    }

    func test_HP가_0이면_하트가_모두_소멸한다() {
        XCTAssertEqual(hearts(0), Array(repeating: .empty, count: 10))
    }

    func test_소수점은_버림한다() {
        // 37.9는 37칸과 같다 — 칸이 차오르는 건 정수 경계에서만이다
        XCTAssertEqual(hearts(37.9), hearts(37))
    }
}
