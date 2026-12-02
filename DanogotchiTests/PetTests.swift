import XCTest
@testable import Danogotchi

final class PetTests: XCTestCase {

    // MARK: - 레벨

    func test_레벨별_요구_경험치는_고정_표를_따른다() {
        let expected = [1_000, 2_105, 3_347, 5_063, 7_423, 10_639, 36_189]
        for (level, required) in expected.enumerated() {
            XCTAssertEqual(Pet.requiredExperience(level: level), required, "레벨 \(level)")
        }
    }

    func test_레벨0은_999에서_승급할_수_없고_1000에서_가능하다() {
        XCTAssertFalse(makePet(level: 0, experience: 999).canLevelUp)
        XCTAssertTrue(makePet(level: 0, experience: 1_000).canLevelUp)
    }

    func test_레벨1은_2105가_필요하다() {
        XCTAssertFalse(makePet(level: 1, experience: 2_104).canLevelUp)
        XCTAssertTrue(makePet(level: 1, experience: 2_105).canLevelUp)
    }

    func test_최고_레벨은_7이고_더_오를_수_없다() {
        let maxed = makePet(level: 7, experience: 999_999)

        XCTAssertTrue(maxed.isMaxLevel)
        XCTAssertFalse(maxed.canLevelUp)
        // 더 채울 곳이 없으므로 게이지는 항상 가득 찬 것으로 본다
        XCTAssertEqual(maxed.levelProgress, 1, accuracy: 0.001)
    }

    func test_레벨6은_아직_최고_레벨이_아니다() {
        XCTAssertFalse(makePet(level: 6).isMaxLevel)
        XCTAssertTrue(makePet(level: 6, experience: 36_189).canLevelUp)
    }

    func test_게이지는_0에서_1로_제한된다() {
        XCTAssertEqual(makePet(level: 0, experience: 0).levelProgress, 0, accuracy: 0.001)
        XCTAssertEqual(makePet(level: 0, experience: 500).levelProgress, 0.5, accuracy: 0.001)
        XCTAssertEqual(makePet(level: 0, experience: 2_500).levelProgress, 1, accuracy: 0.001)
    }

    // MARK: - 부활

    func test_부활은_HP와_돌봄수치를_복구한다() {
        let dead = makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.state.hp, PetState.maxHP, accuracy: 0.001)
        for stat in PetCareStat.allCases {
            XCTAssertGreaterThanOrEqual(pet.state[keyPath: stat.keyPath], PetState.reviveFloor, stat.title)
        }
    }

    func test_부활_직후에는_HP가_곧바로_깎이지_않는다() {
        let dead = makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0)
        guard case .success(let revived) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        let after = revived.state.settled(now: revived.state.updatedAt.addingTimeInterval(29 * 3600))
        XCTAssertEqual(after.hp, PetState.maxHP, accuracy: 0.001)
    }

    func test_부활_페널티는_현재레벨_요구량의_10퍼센트() {
        let dead = makePet(level: 1, experience: 1_000, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.experience, 790)
    }

    func test_부활_페널티는_0_아래로_내려가지_않는다() {
        let dead = makePet(level: 1, experience: 100, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.level, 1)
        XCTAssertEqual(pet.experience, 0)
        XCTAssertEqual(pet.levelProgress, 0, accuracy: 0.001)
    }

    func test_진행률_0퍼센트에서_부활하면_레벨이_한_단계_내려간다() {
        let dead = makePet(level: 2, experience: 0, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.level, 1)
        XCTAssertEqual(pet.experience, 0)
        XCTAssertEqual(pet.levelProgress, 0, accuracy: 0.001)
    }

    func test_레벨0에서는_더_내려가지_않는다() {
        let dead = makePet(level: 0, experience: 0, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.level, 0)
        XCTAssertEqual(pet.experience, 0)
    }

    func test_승급을_미뤄_초과분이_쌓여도_요구량의_10퍼센트만_깎는다() {
        let dead = makePet(level: 0, experience: 2_500, hp: 0)
        guard case .success(let pet) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        XCTAssertEqual(pet.experience, 2_400)
        XCTAssertTrue(pet.canLevelUp)
    }

    func test_살아있는_펫은_부활할_수_없지만_정산_결과는_저장한다() {
        guard case .alive(let pet) = makePet().revived(now: hoursLater(10)) else {
            return XCTFail("alive여야 한다")
        }
        XCTAssertEqual(pet.state.updatedAt, hoursLater(10))
        XCTAssertEqual(pet.state.satiety, 92, accuracy: 0.001)
    }

    func test_부활을_두_번_요청해도_경험치가_한_번만_깎인다() {
        let dead = makePet(level: 1, experience: 1_000, hp: 0)
        guard case .success(let first) = dead.revived(now: testBase) else {
            return XCTFail("성공해야 한다")
        }
        guard case .alive(let second) = first.revived(now: testBase) else {
            return XCTFail("두 번째는 alive여야 한다")
        }
        XCTAssertEqual(second.experience, 790)
    }
}
