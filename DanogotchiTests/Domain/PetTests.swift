@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

final class PetTests {
    // MARK: - 이름

    @Test(arguments: ["", "   ", "\n\t "])
    func blankNameIsInvalidButNotTooLong(name: String) {
        #expect(Pet.validName(name) == nil)
        #expect(!Pet.isNameTooLong(name))
    }

    /// 앞뒤 공백은 빼고 세지만 가운데 공백은 이름에 남는다
    @Test func validNameTrimsOuterWhitespaceOnly() {
        let limit = String(repeating: "가", count: Pet.maxNameLength)
        #expect(Pet.validName("싹") == "싹")
        #expect(Pet.validName("\t\n 새싹 이 \n") == "새싹 이")
        #expect(Pet.validName("  \(limit)  ") == limit)
    }

    @Test func nameOverLimitIsTooLong() {
        for name in [String(repeating: "가", count: Pet.maxNameLength + 1), "가 나 다라마바사아자"] {
            #expect(Pet.validName(name) == nil, "\(name)")
            #expect(Pet.isNameTooLong(name), "\(name)")
        }
    }

    /// 화면에 한 글자로 보이면 한 글자로 센다
    @Test func emojiAndComposedCharactersCountAsOne() {
        let limit = String(repeating: "👩‍👩‍👧‍👦", count: Pet.maxNameLength)
        #expect(Pet.validName(limit) == limit)
        #expect(Pet.isNameTooLong(limit + "🐣"))
    }

    // MARK: - 레벨

    @Test("레벨별 요구 경험치는 고정 표를 따른다") func requiredExperiencePerLevelFollowsFixedTable() {
        let expected = [1000, 2105, 3347, 5063, 7423, 10639, 36189]
        for (level, required) in expected.enumerated() {
            #expect(Pet.requiredExperience(level: level) == required, "레벨 \(level)")
        }
    }

    @Test("레벨0은 999에서 승급할 수 없고 1000에서 가능하다") func level0CannotLevelUpAt999ButCanAt1000() {
        #expect(!makePet(level: 0, experience: 999).canLevelUp)
        #expect(makePet(level: 0, experience: 1000).canLevelUp)
    }

    @Test("레벨1은 2105가 필요하다") func level1Needs2105() {
        #expect(!makePet(level: 1, experience: 2104).canLevelUp)
        #expect(makePet(level: 1, experience: 2105).canLevelUp)
    }

    @Test("최고 레벨은 7이고 더 오를 수 없다") func maxLevelIs7AndCannotRise() {
        let maxed = makePet(level: 7, experience: 999_999)

        #expect(maxed.isMaxLevel)
        #expect(!maxed.canLevelUp)
        #expect(abs(maxed.levelProgress - 1) <= 0.001)
    }

    @Test("레벨6은 아직 최고 레벨이 아니다") func level6IsNotMaxLevelYet() {
        #expect(!makePet(level: 6).isMaxLevel)
        #expect(makePet(level: 6, experience: 36189).canLevelUp)
    }

    @Test("게이지는 0에서 1로 제한된다") func gaugeIsClampedBetween0And1() {
        #expect(abs((makePet(level: 0, experience: 0).levelProgress) - 0) <= 0.001)
        #expect(abs((makePet(level: 0, experience: 500).levelProgress) - 0.5) <= 0.001)
        #expect(abs((makePet(level: 0, experience: 2500).levelProgress) - 1) <= 0.001)
    }

    // MARK: - 부활

    @Test("부활은 HP와 돌봄수치를 복구한다") func reviveRestoresHPAndCareStats() {
        let dead = makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(abs(pet.state.hp - PetState.maxHP) <= 0.001)
        for stat in PetCareStat.allCases {
            #expect(pet.state[keyPath: stat.keyPath] >= PetState.reviveFloor, "\(stat.title)")
        }
    }

    @Test("부활 직후에는 HP가 곧바로 깎이지 않는다") func hpDoesNotDropRightAfterRevive() {
        let dead = makePet(satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0)
        guard case let .success(revived) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        let after = revived.state.settled(now: revived.state.updatedAt.addingTimeInterval(29 * 3600))
        #expect(abs(after.hp - PetState.maxHP) <= 0.001)
    }

    @Test("부활 페널티는 현재레벨 요구량의 10퍼센트") func revivePenaltyIsTenPercentOfCurrentLevelRequirement() {
        let dead = makePet(level: 1, experience: 1000, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(pet.experience == 790)
    }

    @Test("부활 페널티는 0 아래로 내려가지 않는다") func revivePenaltyDoesNotGoBelowZero() {
        let dead = makePet(level: 1, experience: 100, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(pet.level == 1)
        #expect(pet.experience == 0)
        #expect(abs(pet.levelProgress - 0) <= 0.001)
    }

    @Test("진행률 0퍼센트에서 부활하면 레벨이 한 단계 내려간다") func reviveAtZeroProgressDropsOneLevel() {
        let dead = makePet(level: 2, experience: 0, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(pet.level == 1)
        #expect(pet.experience == 0)
        #expect(abs(pet.levelProgress - 0) <= 0.001)
    }

    @Test("레벨0에서는 더 내려가지 않는다") func level0DoesNotDropFurther() {
        let dead = makePet(level: 0, experience: 0, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(pet.level == 0)
        #expect(pet.experience == 0)
    }

    @Test("승급을 미뤄 초과분이 쌓여도 요구량의 10퍼센트만 깎는다") func deferredLevelUpExcessStillLosesOnlyTenPercent() {
        let dead = makePet(level: 0, experience: 2500, hp: 0)
        guard case let .success(pet) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        #expect(pet.experience == 2400)
        #expect(pet.canLevelUp)
    }

    @Test("살아있는 펫은 부활할 수 없지만 정산 결과는 저장한다") func alivePetCannotReviveButSettlementIsSaved() {
        guard case let .alive(pet) = makePet().revived(now: hoursLater(10)) else {
            Issue.record("alive여야 한다")
            return
        }
        #expect(pet.state.updatedAt == hoursLater(10))
        #expect(abs(pet.state.satiety - 92) <= 0.001)
    }

    @Test("부활을 두 번 요청해도 경험치가 한 번만 깎인다") func revivingTwiceDeductsExperienceOnce() {
        let dead = makePet(level: 1, experience: 1000, hp: 0)
        guard case let .success(first) = dead.revived(now: testBase) else {
            Issue.record("성공해야 한다")
            return
        }
        guard case let .alive(second) = first.revived(now: testBase) else {
            Issue.record("두 번째는 alive여야 한다")
            return
        }
        #expect(second.experience == 790)
    }
}
