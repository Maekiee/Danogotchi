import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class PetUseCaseTests {
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })
    private let stored = LockIsolated<Pet?>(nil)

    // MARK: - 조회

    @Test("조회는 정산 결과를 저장한다") func fetchSavesSettledResult() throws {
        stored.setValue(makePet(stateUpdatedAt: hoursAgo(24)))

        let info = try #require(try DefaultFetchPetStateUseCase(petRepository: pets, now: { testBase }).execute())

        #expect(abs(info.pet.state.satiety - 80.8) <= 0.01)
        #expect(info.pet.state.updatedAt == testBase)
        #expect(stored.value == info.pet)
    }

    @Test("연속 조회가 같은 경과를 두 번 적용하지 않는다") func consecutiveReadsDoNotApplySameElapsedTimeTwice() throws {
        stored.setValue(makePet(stateUpdatedAt: hoursAgo(24)))
        let useCase = DefaultFetchPetStateUseCase(petRepository: pets, now: { testBase })

        let first = try useCase.execute()
        #expect(try useCase.execute() == first)
    }

    @Test("펫이 없으면 조회도 조작도 nil을 돌려준다") func missingPetReturnsNil() throws {
        #expect(try DefaultFetchPetStateUseCase(petRepository: pets, now: { testBase }).execute() == nil)
        #expect(try makeCare().execute(stat: .satiety) == nil)
        #expect(try makeLevelUp().execute() == nil)
        #expect(try makeRevive().execute() == nil)
        #expect(try DefaultAdjustPetLevelUseCase(petRepository: pets, now: { testBase }).execute(delta: 1) == nil)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    // MARK: - 돌보기

    @Test("돌보기는 감소분 위에 25를 더해 저장한다") func careAdds25OnTopOfDecayAndSaves() throws {
        stored.setValue(makePet(satiety: 50, stateUpdatedAt: hoursAgo(24)))

        let result = try #require(try makeCare().execute(stat: .satiety))

        #expect(result.rejection == nil)
        #expect(abs(result.info.pet.state.satiety - 55.8) <= 0.01)
        #expect(stored.value == result.info.pet)
        #expect(analytics.trackCalls.value == [.petCared(stat: .satiety)])
    }

    /// 감소가 계속 일어나므로 "이미 100"은 경과 시간이 `0` 이하일 때만 성립한다
    @Test("이미 100이면 거절하지만 정산분은 저장한다") func careAt100IsRejectedButSettlementIsSaved() throws {
        stored.setValue(makePet(stateUpdatedAt: testBase.addingTimeInterval(60)))

        let result = try #require(try makeCare().execute(stat: .satiety))

        #expect(result.rejection == .alreadyFull)
        #expect(stored.value?.state.satiety == 100)
        #expect(stored.value?.state.updatedAt == testBase)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("사망 상태에서 돌보기는 거절되지만 정산분은 저장한다") func careWhenDeadIsRejectedButSettlementIsSaved() throws {
        stored.setValue(makePet(satiety: 50, hp: 0, stateUpdatedAt: hoursAgo(24)))

        let result = try #require(try makeCare().execute(stat: .satiety))

        #expect(result.rejection == .dead)
        #expect(abs((stored.value?.state.satiety ?? 0) - 30.8) <= 0.01)
        #expect(stored.value?.state.hp == 0)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    // MARK: - 레벨

    @Test("경험치가 부족하면 직접 호출해도 레벨이 오르지 않는다") func levelUpWithoutEnoughExperienceIsRejected() throws {
        stored.setValue(makePet(experience: 999, stateUpdatedAt: hoursAgo(1)))

        let result = try #require(try makeLevelUp().execute())

        #expect(result.rejection == .notEnoughExperience)
        #expect(stored.value?.level == 0)
        #expect(stored.value?.state.updatedAt == testBase, "거절돼도 정산분은 저장한다")
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("사망 상태에서 레벨업은 거절되지만 정산분은 저장한다") func levelUpWhenDeadIsRejectedButSettlementIsSaved() throws {
        stored.setValue(makePet(experience: 1000, hp: 0, stateUpdatedAt: hoursAgo(1)))

        let result = try #require(try makeLevelUp().execute())

        #expect(result.rejection == .dead)
        #expect(!result.info.canLevelUp)
        #expect(stored.value?.level == 0)
        #expect(stored.value?.experience == 1000)
        #expect(stored.value?.state.updatedAt == testBase)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    @Test("레벨업은 초과 경험치를 버린다") func levelUpDropsExcessExperience() throws {
        stored.setValue(makePet(experience: 2500, stateUpdatedAt: hoursAgo(1)))

        let result = try #require(try makeLevelUp().execute())

        #expect(result.rejection == nil)
        #expect(result.info.progress == 0)
        #expect(!result.info.canLevelUp)
        #expect(stored.value?.level == 1)
        #expect(stored.value?.experience == 0)
        #expect(analytics.trackCalls.value == [.petLeveledUp(level: 1)])
    }

    @Test("테스트용 레벨 조절은 경험치를 두고 정책 범위 안에서만 움직인다") func debugLevelAdjustKeepsExperienceAndStaysWithinPolicy() throws {
        stored.setValue(makePet(experience: 500, stateUpdatedAt: hoursAgo(1)))
        let useCase = DefaultAdjustPetLevelUseCase(petRepository: pets, now: { testBase })

        for (delta, level) in [(-1, 0), (1, 1), (Pet.maxLevel + 5, Pet.maxLevel)] {
            _ = try useCase.execute(delta: delta)
            #expect(stored.value?.level == level, "\(delta)")
        }
        #expect(stored.value?.experience == 500)
    }

    // MARK: - 부활

    @Test("부활은 HP와 수치와 페널티를 한 번에 저장한다") func reviveSavesHPStatsAndPenaltyTogether() throws {
        stored.setValue(makePet(
            level: 1, experience: 1000,
            satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 0,
            stateUpdatedAt: hoursAgo(24)
        ))

        let result = try #require(try makeRevive().execute())

        #expect(result.rejection == nil)
        let saved = try #require(stored.value)
        #expect(saved.state.hp == PetState.maxHP)
        for stat in PetCareStat.allCases {
            #expect(saved.state[keyPath: stat.keyPath] >= PetState.reviveFloor)
        }
        #expect(saved.experience == 790)
        #expect(saved.level == 1)
        #expect(analytics.trackCalls.value == [.petRevived])
    }

    @Test("살아 있으면 부활을 거절한다") func reviveIsRejectedWhileAlive() throws {
        stored.setValue(makePet(stateUpdatedAt: hoursAgo(1)))

        let result = try #require(try makeRevive().execute())

        #expect(result.rejection == .alive)
        #expect(stored.value?.state.hp == PetState.maxHP)
        #expect(stored.value?.state.updatedAt == testBase, "거절돼도 정산분은 저장한다")
        #expect(analytics.trackCalls.value.isEmpty)
    }

    // MARK: - 생성

    @Test("생성은 모든 수치를 최대로 시작하고 한 번 기록한다") func creationStartsAllStatsAtMax() throws {
        let id = UUID()
        let useCase = DefaultCreatePetUseCase(
            petRepository: MockPetRepository(createPetHandler: { $0 }),
            analytics: analytics, makeID: { id }, now: { testBase }
        )

        let pet = try useCase.execute(type: .sprout, name: "새싹")

        #expect(pet.id == id)
        #expect(pet.name == "새싹")
        #expect(pet.level == 0)
        #expect(pet.experience == 0)
        #expect(pet.state.hp == PetState.maxHP)
        for stat in PetCareStat.allCases {
            #expect(pet.state[keyPath: stat.keyPath] == PetState.initialStat)
        }
        #expect(analytics.trackCalls.value == [.petCreated(type: .sprout)])
    }

    @Test("이미 펫이 있으면 기존 펫을 돌려주고 기록하지 않는다") func creatingAgainReturnsExistingPetWithoutTracking() throws {
        let existing = makePet(name: "첫째")
        let useCase = DefaultCreatePetUseCase(
            petRepository: MockPetRepository(createPetHandler: { _ in existing }),
            analytics: analytics, makeID: { UUID() }, now: { testBase }
        )

        #expect(try useCase.execute(type: .sprout, name: "둘째") == existing)
        #expect(analytics.trackCalls.value.isEmpty)
    }

    // MARK: - 온보딩 진행

    @Test("온보딩은 테마 다음 펫 순서로 이어진다") func onboardingProgressNeedsThemeThenPet() throws {
        let settings = FakeUserSettingsRepository()
        let useCase = DefaultFetchOnboardingProgressUseCase(userSettings: settings, petRepository: pets)
        #expect(try useCase.execute() == .needsTheme)

        stored.setValue(makePet())
        #expect(try useCase.execute() == .needsTheme, "펫만 있고 테마가 없으면 미완료")

        settings.currentThemeImageFileName = "theme.heic"
        #expect(try useCase.execute() == .completed)

        stored.setValue(nil)
        #expect(try useCase.execute() == .needsPet)
    }

    @Test("테마 선택은 원본 URL만 있어도 인정된다") func themeSelectionCountsWithOnlyRawURL() throws {
        let settings = FakeUserSettingsRepository()
        settings.currentThemeUrl = "https://images.example.test/previous"

        #expect(try DefaultFetchOnboardingProgressUseCase(userSettings: settings, petRepository: pets).execute() == .needsPet)
    }

    private var pets: MockPetRepository {
        MockPetRepository(
            readPetHandler: { [stored] in stored.value },
            updatePetHandler: { [stored] pet in stored.setValue(pet) }
        )
    }

    private func makeCare() -> DefaultCarePetUseCase {
        DefaultCarePetUseCase(petRepository: pets, analytics: analytics, now: { testBase })
    }

    private func makeLevelUp() -> DefaultLevelUpPetUseCase {
        DefaultLevelUpPetUseCase(petRepository: pets, analytics: analytics, now: { testBase })
    }

    private func makeRevive() -> DefaultRevivePetUseCase {
        DefaultRevivePetUseCase(petRepository: pets, analytics: analytics, now: { testBase })
    }
}
