import CoreData
@testable import Danogotchi
import Foundation
import Testing

@Suite(.tags(.integration))
@MainActor
final class PetPersistenceTests {
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var context: NSManagedObjectContext!
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var repository: DefaultPetRepository!

    init() {
        context = makeInMemoryContext()
        repository = DefaultPetRepository(context: context)
    }

    deinit {
        repository = nil
        context = nil
    }

    private func petCount() -> Int {
        ((try? context.fetch(PetEntity.fetchRequest())) ?? []).count
    }

    // MARK: - Repository

    @Test("처음에는 펫이 없다") func noPetInitially() throws {
        #expect(try (repository.readPet()) == nil)
        #expect(petCount() == 0)
    }

    @Test("생성한 펫을 모든 필드 그대로 다시 읽는다") func createdPetReadsBackWithAllFields() throws {
        let pet = makePet(
            level: 3,
            experience: 640,
            satiety: 71.5,
            hydration: 62.25,
            fun: 48,
            cleanliness: 19.75,
            hp: 27.5,
            stateUpdatedAt: hoursAgo(5)
        )
        _ = try repository.createPet(pet)

        guard let saved = try repository.readPet() else {
            Issue.record("펫 저장 실패")
            return
        }
        #expect(saved.id == pet.id)
        #expect(saved.type == pet.type)
        #expect(saved.name == pet.name)
        #expect(saved.level == 3)
        #expect(saved.experience == 640)
        #expect(saved.state.satiety == 71.5)
        #expect(saved.state.hydration == 62.25)
        #expect(saved.state.fun == 48)
        #expect(saved.state.cleanliness == 19.75)
        #expect(saved.state.hp == 27.5)
        #expect(abs(saved.state.updatedAt.timeIntervalSince1970 - pet.state.updatedAt.timeIntervalSince1970) <= 0.001)
    }

    @Test("이미 펫이 있으면 새로 만들지 않고 기존 펫을 돌려준다") func existingPetIsReturnedInsteadOfCreatingNew() throws {
        let first = try #require(try repository.createPet(makePet(name: "첫째")))
        let second = try #require(try repository.createPet(makePet(name: "둘째")))

        #expect(second.id == first.id)
        #expect(second.name == "첫째")
        #expect(petCount() == 1)
    }

    @Test("전체 저장이 정산 결과를 그대로 덮어쓴다") func fullSaveOverwritesWithSettledResult() throws {
        let pet = try #require(try repository.createPet(makePet(satiety: 60, stateUpdatedAt: hoursAgo(10))))
        var settled = pet
        settled.state = pet.state.settled(now: testBase)

        try repository.updatePet(settled)

        guard let saved = try repository.readPet() else {
            Issue.record("펫 저장 실패")
            return
        }
        #expect(abs(saved.state.satiety - settled.state.satiety) <= 0.0001)
        #expect(abs(saved.state.hp - settled.state.hp) <= 0.0001)
        #expect(abs(saved.state.updatedAt.timeIntervalSince1970 - settled.state.updatedAt.timeIntervalSince1970) <= 0.001)
    }

    @Test("경험치 가산은 다른 필드를 건드리지 않는다") func addingExperienceLeavesOtherFieldsUntouched() throws {
        let stateUpdatedAt = hoursAgo(24)
        _ = try repository.createPet(
            makePet(experience: 40, satiety: 30, hp: 12, stateUpdatedAt: stateUpdatedAt)
        )

        #expect(try (repository.addExperience(60)) == 100)

        guard let saved = try repository.readPet() else {
            Issue.record("펫 저장 실패")
            return
        }
        #expect(saved.experience == 100)
        #expect(saved.state.satiety == 30)
        #expect(saved.state.hp == 12)
        #expect(abs(saved.state.updatedAt.timeIntervalSince1970 - stateUpdatedAt.timeIntervalSince1970) <= 0.001)
    }

    @Test("펫이 없으면 경험치 가산은 실패한다") func addingExperienceFailsWithoutPet() {
        #expect(throws: Error.self) { try repository.addExperience(10) }
    }

    // MARK: - FetchPetStateUseCase

    @Test("조회는 정산 결과를 저장한다") func readingSavesSettledResult() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(24)))
        let useCase = DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase })

        guard let info = try useCase.execute() else {
            Issue.record("조회 실패")
            return
        }

        // 24시간 방치 — 포만감 100 - 24 × 0.8
        #expect(abs(info.pet.state.satiety - 80.8) <= 0.01)
        #expect(try abs((repository.readPet()?.state.satiety ?? 0) - 80.8) <= 0.01)
        #expect(try (repository.readPet()?.state.updatedAt) == testBase)
    }

    @Test("펫이 없으면 조회는 nil을 돌려준다") func readingReturnsNilWithoutPet() throws {
        #expect(try (DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase }).execute()) == nil)
    }

    @Test("연속 조회가 같은 경과를 두 번 적용하지 않는다") func consecutiveReadsDoNotApplySameElapsedTimeTwice() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(24)))
        let useCase = DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase })

        let first = try useCase.execute()
        let second = try useCase.execute()

        #expect(abs((second?.pet.state.satiety ?? 0) - (first?.pet.state.satiety ?? -1)) <= 0.01)
    }

    // MARK: - CarePetUseCase

    @Test("돌보기는 감소분 위에 25를 더해 저장한다") func careAdds25OnTopOfDecayAndSaves() throws {
        _ = try repository.createPet(makePet(satiety: 50, stateUpdatedAt: hoursAgo(24)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        // 50 - 24 × 0.8 = 30.8 → +25
        #expect(result?.rejection == nil)
        #expect(try abs((repository.readPet()?.state.satiety ?? 0) - 55.8) <= 0.01)
        #expect(analytics.events == [.petCared(stat: .satiety)])
    }

    /// 감소가 계속 일어나므로 "이미 100"은 경과 시간이 `0` 이하일 때만 성립한다 —
    /// 기기 시각을 미래로 옮겼다 되돌린 상황이다. 거절돼도 타임스탬프 재동기화는 저장돼야 한다.
    @Test("이미 100이면 거절하지만 정산분은 저장한다") func careAt100IsRejectedButSettlementIsSaved() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: testBase.addingTimeInterval(60)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        #expect(result?.rejection == .alreadyFull)
        #expect(try (repository.readPet()?.state.satiety ?? 0) == 100)
        #expect(try (repository.readPet()?.state.updatedAt) == testBase)
        #expect(analytics.events.isEmpty)
    }

    @Test("사망 상태에서 돌보기는 거절되지만 정산분은 저장한다") func careWhenDeadIsRejectedButSettlementIsSaved() throws {
        _ = try repository.createPet(makePet(satiety: 50, hp: 0, stateUpdatedAt: hoursAgo(24)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        #expect(result?.rejection == .dead)
        // 회복분 25는 붙지 않고 감소분만 저장된다
        #expect(try abs((repository.readPet()?.state.satiety ?? 0) - 30.8) <= 0.01)
        #expect(try (repository.readPet()?.state.hp ?? -1) == 0)
        #expect(analytics.events.isEmpty)
    }

    // MARK: - LevelUpPetUseCase

    @Test("경험치가 부족하면 직접 호출해도 레벨이 오르지 않는다") func levelUpWithoutEnoughExperienceDoesNothing() throws {
        _ = try repository.createPet(makePet(experience: 999, stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultLevelUpPetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        #expect(result?.rejection == .notEnoughExperience)
        #expect(try (repository.readPet()?.level) == 0)
        #expect(analytics.events.isEmpty)
    }

    @Test("레벨업은 초과 경험치를 버린다") func levelUpDropsExcessExperience() throws {
        _ = try repository.createPet(makePet(experience: 2500, stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultLevelUpPetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        #expect(result?.rejection == nil)
        #expect(try (repository.readPet()?.level) == 1)
        // 요구량 1,000을 넘긴 1,500은 이월되지 않는다
        #expect(try (repository.readPet()?.experience) == 0)
        #expect(abs((result?.info.progress ?? -1) - 0) <= 0.001)
        #expect(result?.info.canLevelUp == false)
        #expect(analytics.events == [.petLeveledUp(level: 1)])
    }

    // MARK: - AdjustPetLevelUseCase

    @Test("테스트용 레벨 조절은 경험치를 두고 정책 범위 안에서만 움직인다") func debugLevelAdjustKeepsExperienceAndStaysWithinPolicy() throws {
        _ = try repository.createPet(makePet(experience: 500, stateUpdatedAt: hoursAgo(1)))
        let useCase = DefaultAdjustPetLevelUseCase(petRepository: repository, now: { testBase })

        _ = try useCase.execute(delta: -1)
        #expect(try (repository.readPet()?.level) == 0)

        _ = try useCase.execute(delta: 1)
        #expect(try (repository.readPet()?.level) == 1)
        // 요구 경험치를 건너뛰기만 하고 경험치 자체는 그대로 둔다
        #expect(try (repository.readPet()?.experience) == 500)

        _ = try useCase.execute(delta: Pet.maxLevel + 5)
        #expect(try (repository.readPet()?.level) == Pet.maxLevel)
    }

    // MARK: - RevivePetUseCase

    @Test("부활은 HP와 수치와 페널티를 한 번에 저장한다") func reviveSavesHPStatsAndPenaltyTogether() throws {
        _ = try repository.createPet(
            makePet(
                level: 1,
                experience: 1000,
                satiety: 0, hydration: 0, fun: 0, cleanliness: 0,
                hp: 0,
                stateUpdatedAt: hoursAgo(24)
            )
        )
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultRevivePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        #expect(result?.rejection == nil)
        guard let saved = try repository.readPet() else {
            Issue.record("펫 저장 실패")
            return
        }
        #expect(saved.state.hp == PetState.maxHP)
        for stat in PetCareStat.allCases {
            #expect(saved.state[keyPath: stat.keyPath] >= PetState.reviveFloor)
        }
        // 레벨 1 요구량 2,105의 10%
        #expect(saved.experience == 790)
        #expect(saved.level == 1)
        #expect(analytics.events == [.petRevived])
    }

    @Test("살아 있으면 부활을 거절한다") func reviveIsRejectedWhileAlive() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultRevivePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        #expect(result?.rejection == .alive)
        #expect(try (repository.readPet()?.state.hp ?? -1) == PetState.maxHP)
        #expect(analytics.events.isEmpty)
    }

    // MARK: - CreatePetUseCase

    @Test("생성은 모든 수치를 최대로 시작한다") func creationStartsAllStatsAtMax() throws {
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCreatePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let pet = try #require(try useCase.execute(type: .sprout, name: "새싹"))

        #expect(pet.name == "새싹")
        #expect(pet.level == 0)
        #expect(pet.experience == 0)
        #expect(pet.state.hp == PetState.maxHP)
        for stat in PetCareStat.allCases {
            #expect(pet.state[keyPath: stat.keyPath] == PetState.initialStat)
        }
        #expect(analytics.events == [.petCreated(type: .sprout)])
    }

    @Test("생성을 두 번 호출해도 펫은 한 마리다") func creatingTwiceLeavesOnePet() throws {
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCreatePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let first = try #require(try useCase.execute(type: .sprout, name: "새싹"))
        let second = try #require(try useCase.execute(type: .sprout, name: "다른이름"))

        #expect(second.id == first.id)
        #expect(second.name == "새싹")
        #expect(petCount() == 1)
        #expect(analytics.events == [.petCreated(type: .sprout)], "기존 펫이 돌아오면 기록하지 않는다")
    }

    // MARK: - OnboardingProgressUseCase

    @Test("온보딩 완료는 테마와 펫이 모두 있어야 한다") func onboardingCompleteNeedsBothThemeAndPet() throws {
        let userSettings = TestUserSettings()
        let useCase = DefaultOnboardingProgressUseCase(userSettings: userSettings, petRepository: repository)

        #expect(!useCase.hasSelectedTheme)
        #expect(try !(useCase.isComplete()))

        _ = try repository.createPet(makePet())
        #expect(try !(useCase.isComplete()), "펫만 있고 테마가 없으면 미완료")

        userSettings.currentThemeImageFileName = "theme.heic"
        #expect(useCase.hasSelectedTheme)
        #expect(try useCase.isComplete())
    }

    @Test("테마 선택은 원본 URL만 있어도 인정된다") func themeSelectionCountsWithOnlyRawURL() throws {
        let userSettings = TestUserSettings()
        userSettings.currentThemeUrl = "https://images.example.test/previous"
        let useCase = DefaultOnboardingProgressUseCase(userSettings: userSettings, petRepository: repository)

        #expect(useCase.hasSelectedTheme)
        #expect(try !(useCase.isComplete()), "테마만 있고 펫이 없으면 미완료")
    }

    // MARK: - EarnExperienceUseCase

    private func makeEarnExperienceUseCase() -> DefaultEarnExperienceUseCase {
        DefaultEarnExperienceUseCase(
            learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
            petRepository: repository,
            analytics: NoopAnalyticsTracker()
        )
    }

    @Test("경험치 적립은 경험치만 올리고 정산 시각을 보존한다") func earningExperienceRaisesOnlyExperienceAndKeepsSettleTime() throws {
        let stateUpdatedAt = hoursAgo(24)
        _ = try repository.createPet(makePet(hp: 20, stateUpdatedAt: stateUpdatedAt))

        let gain = try makeEarnExperienceUseCase().commit(earned: 30, correct: 2, total: 4)

        #expect(gain.total == 30)
        guard let saved = try repository.readPet() else {
            Issue.record("펫 저장 실패")
            return
        }
        #expect(saved.experience == 30)
        #expect(saved.state.hp == 20)
        #expect(abs(saved.state.updatedAt.timeIntervalSince1970 - stateUpdatedAt.timeIntervalSince1970) <= 0.001)
    }

    @Test("펫이 없으면 획득 성공을 반환하지 않는다") func earningDoesNotReportSuccessWithoutPet() throws {
        #expect(throws: Error.self) { try makeEarnExperienceUseCase().commit(earned: 30, correct: 4, total: 4) }
        #expect(try (repository.readPet()) == nil)
    }
}
