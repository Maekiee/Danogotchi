import CoreData
@testable import Danogotchi
import XCTest

final class PetPersistenceTests: XCTestCase {
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var context: NSManagedObjectContext!
    // swiftlint:disable:next implicitly_unwrapped_optional
    private var repository: DefaultPetRepository!

    override func setUp() {
        super.setUp()
        context = makeInMemoryContext()
        repository = DefaultPetRepository(context: context)
    }

    override func tearDown() {
        repository = nil
        context = nil
        super.tearDown()
    }

    private func petCount() -> Int {
        ((try? context.fetch(PetEntity.fetchRequest())) ?? []).count
    }

    // MARK: - Repository

    func test_처음에는_펫이_없다() throws {
        XCTAssertNil(try repository.readPet())
        XCTAssertEqual(petCount(), 0)
    }

    func test_생성한_펫을_모든_필드_그대로_다시_읽는다() throws {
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

        guard let saved = try repository.readPet() else { return XCTFail("펫 저장 실패") }
        XCTAssertEqual(saved.id, pet.id)
        XCTAssertEqual(saved.type, pet.type)
        XCTAssertEqual(saved.name, pet.name)
        XCTAssertEqual(saved.level, 3)
        XCTAssertEqual(saved.experience, 640)
        XCTAssertEqual(saved.state.satiety, 71.5)
        XCTAssertEqual(saved.state.hydration, 62.25)
        XCTAssertEqual(saved.state.fun, 48)
        XCTAssertEqual(saved.state.cleanliness, 19.75)
        XCTAssertEqual(saved.state.hp, 27.5)
        XCTAssertEqual(
            saved.state.updatedAt.timeIntervalSince1970,
            pet.state.updatedAt.timeIntervalSince1970,
            accuracy: 0.001
        )
    }

    func test_이미_펫이_있으면_새로_만들지_않고_기존_펫을_돌려준다() throws {
        let first = try XCTUnwrap(try repository.createPet(makePet(name: "첫째")))
        let second = try XCTUnwrap(try repository.createPet(makePet(name: "둘째")))

        XCTAssertEqual(second.id, first.id)
        XCTAssertEqual(second.name, "첫째")
        XCTAssertEqual(petCount(), 1)
    }

    func test_전체_저장이_정산_결과를_그대로_덮어쓴다() throws {
        let pet = try XCTUnwrap(try repository.createPet(makePet(satiety: 60, stateUpdatedAt: hoursAgo(10))))
        var settled = pet
        settled.state = pet.state.settled(now: testBase)

        try repository.updatePet(settled)

        guard let saved = try repository.readPet() else { return XCTFail("펫 저장 실패") }
        XCTAssertEqual(saved.state.satiety, settled.state.satiety, accuracy: 0.0001)
        XCTAssertEqual(saved.state.hp, settled.state.hp, accuracy: 0.0001)
        XCTAssertEqual(
            saved.state.updatedAt.timeIntervalSince1970,
            settled.state.updatedAt.timeIntervalSince1970,
            accuracy: 0.001
        )
    }

    func test_경험치_가산은_다른_필드를_건드리지_않는다() throws {
        let stateUpdatedAt = hoursAgo(24)
        _ = try repository.createPet(
            makePet(experience: 40, satiety: 30, hp: 12, stateUpdatedAt: stateUpdatedAt)
        )

        XCTAssertEqual(try repository.addExperience(60), 100)

        guard let saved = try repository.readPet() else { return XCTFail("펫 저장 실패") }
        XCTAssertEqual(saved.experience, 100)
        XCTAssertEqual(saved.state.satiety, 30)
        XCTAssertEqual(saved.state.hp, 12)
        XCTAssertEqual(
            saved.state.updatedAt.timeIntervalSince1970,
            stateUpdatedAt.timeIntervalSince1970,
            accuracy: 0.001
        )
    }

    func test_펫이_없으면_경험치_가산은_실패한다() throws {
        XCTAssertThrowsError(try repository.addExperience(10))
    }

    // MARK: - FetchPetStateUseCase

    func test_조회는_정산_결과를_저장한다() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(24)))
        let useCase = DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase })

        guard let info = try useCase.execute() else { return XCTFail("조회 실패") }

        // 24시간 방치 — 포만감 100 - 24 × 0.8
        XCTAssertEqual(info.pet.state.satiety, 80.8, accuracy: 0.01)
        XCTAssertEqual(try repository.readPet()?.state.satiety ?? 0, 80.8, accuracy: 0.01)
        XCTAssertEqual(try repository.readPet()?.state.updatedAt, testBase)
    }

    func test_펫이_없으면_조회는_nil을_돌려준다() throws {
        XCTAssertNil(try DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase }).execute())
    }

    func test_연속_조회가_같은_경과를_두_번_적용하지_않는다() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(24)))
        let useCase = DefaultFetchPetStateUseCase(petRepository: repository, now: { testBase })

        let first = try useCase.execute()
        let second = try useCase.execute()

        XCTAssertEqual(second?.pet.state.satiety ?? 0, first?.pet.state.satiety ?? -1, accuracy: 0.01)
    }

    // MARK: - CarePetUseCase

    func test_돌보기는_감소분_위에_25를_더해_저장한다() throws {
        _ = try repository.createPet(makePet(satiety: 50, stateUpdatedAt: hoursAgo(24)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        // 50 - 24 × 0.8 = 30.8 → +25
        XCTAssertNil(result?.rejection)
        XCTAssertEqual(try repository.readPet()?.state.satiety ?? 0, 55.8, accuracy: 0.01)
        XCTAssertEqual(analytics.events, [.petCared(stat: .satiety)])
    }

    /// 감소가 계속 일어나므로 "이미 100"은 경과 시간이 `0` 이하일 때만 성립한다 —
    /// 기기 시각을 미래로 옮겼다 되돌린 상황이다. 거절돼도 타임스탬프 재동기화는 저장돼야 한다.
    func test_이미_100이면_거절하지만_정산분은_저장한다() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: testBase.addingTimeInterval(60)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        XCTAssertEqual(result?.rejection, .alreadyFull)
        XCTAssertEqual(try repository.readPet()?.state.satiety ?? 0, 100)
        XCTAssertEqual(try repository.readPet()?.state.updatedAt, testBase)
        XCTAssertEqual(analytics.events, [])
    }

    func test_사망_상태에서_돌보기는_거절되지만_정산분은_저장한다() throws {
        _ = try repository.createPet(makePet(satiety: 50, hp: 0, stateUpdatedAt: hoursAgo(24)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute(stat: .satiety)

        XCTAssertEqual(result?.rejection, .dead)
        // 회복분 25는 붙지 않고 감소분만 저장된다
        XCTAssertEqual(try repository.readPet()?.state.satiety ?? 0, 30.8, accuracy: 0.01)
        XCTAssertEqual(try repository.readPet()?.state.hp ?? -1, 0)
        XCTAssertEqual(analytics.events, [])
    }

    // MARK: - LevelUpPetUseCase

    func test_경험치가_부족하면_직접_호출해도_레벨이_오르지_않는다() throws {
        _ = try repository.createPet(makePet(experience: 999, stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultLevelUpPetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        XCTAssertEqual(result?.rejection, .notEnoughExperience)
        XCTAssertEqual(try repository.readPet()?.level, 0)
        XCTAssertEqual(analytics.events, [])
    }

    func test_레벨업은_초과_경험치를_버린다() throws {
        _ = try repository.createPet(makePet(experience: 2500, stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultLevelUpPetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        XCTAssertNil(result?.rejection)
        XCTAssertEqual(try repository.readPet()?.level, 1)
        // 요구량 1,000을 넘긴 1,500은 이월되지 않는다
        XCTAssertEqual(try repository.readPet()?.experience, 0)
        XCTAssertEqual(result?.info.progress ?? -1, 0, accuracy: 0.001)
        XCTAssertEqual(result?.info.canLevelUp, false)
        XCTAssertEqual(analytics.events, [.petLeveledUp(level: 1)])
    }

    // MARK: - AdjustPetLevelUseCase

    func test_테스트용_레벨_조절은_경험치를_두고_정책_범위_안에서만_움직인다() throws {
        _ = try repository.createPet(makePet(experience: 500, stateUpdatedAt: hoursAgo(1)))
        let useCase = DefaultAdjustPetLevelUseCase(petRepository: repository, now: { testBase })

        _ = try useCase.execute(delta: -1)
        XCTAssertEqual(try repository.readPet()?.level, 0)

        _ = try useCase.execute(delta: 1)
        XCTAssertEqual(try repository.readPet()?.level, 1)
        // 요구 경험치를 건너뛰기만 하고 경험치 자체는 그대로 둔다
        XCTAssertEqual(try repository.readPet()?.experience, 500)

        _ = try useCase.execute(delta: Pet.maxLevel + 5)
        XCTAssertEqual(try repository.readPet()?.level, Pet.maxLevel)
    }

    // MARK: - RevivePetUseCase

    func test_부활은_HP와_수치와_페널티를_한_번에_저장한다() throws {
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

        XCTAssertNil(result?.rejection)
        guard let saved = try repository.readPet() else { return XCTFail("펫 저장 실패") }
        XCTAssertEqual(saved.state.hp, PetState.maxHP)
        for stat in PetCareStat.allCases {
            XCTAssertGreaterThanOrEqual(saved.state[keyPath: stat.keyPath], PetState.reviveFloor)
        }
        // 레벨 1 요구량 2,105의 10%
        XCTAssertEqual(saved.experience, 790)
        XCTAssertEqual(saved.level, 1)
        XCTAssertEqual(analytics.events, [.petRevived])
    }

    func test_살아_있으면_부활을_거절한다() throws {
        _ = try repository.createPet(makePet(stateUpdatedAt: hoursAgo(1)))
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultRevivePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let result = try useCase.execute()

        XCTAssertEqual(result?.rejection, .alive)
        XCTAssertEqual(try repository.readPet()?.state.hp ?? -1, PetState.maxHP)
        XCTAssertEqual(analytics.events, [])
    }

    // MARK: - CreatePetUseCase

    func test_생성은_모든_수치를_최대로_시작한다() throws {
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCreatePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let pet = try XCTUnwrap(try useCase.execute(type: .sprout, name: "새싹"))

        XCTAssertEqual(pet.name, "새싹")
        XCTAssertEqual(pet.level, 0)
        XCTAssertEqual(pet.experience, 0)
        XCTAssertEqual(pet.state.hp, PetState.maxHP)
        for stat in PetCareStat.allCases {
            XCTAssertEqual(pet.state[keyPath: stat.keyPath], PetState.initialStat)
        }
        XCTAssertEqual(analytics.events, [.petCreated(type: .sprout)])
    }

    func test_생성을_두_번_호출해도_펫은_한_마리다() throws {
        let analytics = SpyAnalyticsTracker()
        let useCase = DefaultCreatePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })

        let first = try XCTUnwrap(try useCase.execute(type: .sprout, name: "새싹"))
        let second = try XCTUnwrap(try useCase.execute(type: .sprout, name: "다른이름"))

        XCTAssertEqual(second.id, first.id)
        XCTAssertEqual(second.name, "새싹")
        XCTAssertEqual(petCount(), 1)
        XCTAssertEqual(analytics.events, [.petCreated(type: .sprout)], "기존 펫이 돌아오면 기록하지 않는다")
    }

    // MARK: - OnboardingProgressUseCase

    func test_온보딩_완료는_테마와_펫이_모두_있어야_한다() throws {
        let userSettings = TestUserSettings()
        let useCase = DefaultOnboardingProgressUseCase(userSettings: userSettings, petRepository: repository)

        XCTAssertFalse(useCase.hasSelectedTheme)
        XCTAssertFalse(try useCase.isComplete())

        _ = try repository.createPet(makePet())
        XCTAssertFalse(try useCase.isComplete(), "펫만 있고 테마가 없으면 미완료")

        userSettings.currentThemeImageFileName = "theme.heic"
        XCTAssertTrue(useCase.hasSelectedTheme)
        XCTAssertTrue(try useCase.isComplete())
    }

    func test_테마_선택은_원본_URL만_있어도_인정된다() throws {
        let userSettings = TestUserSettings()
        userSettings.currentThemeUrl = "https://images.example.test/previous"
        let useCase = DefaultOnboardingProgressUseCase(userSettings: userSettings, petRepository: repository)

        XCTAssertTrue(useCase.hasSelectedTheme)
        XCTAssertFalse(try useCase.isComplete(), "테마만 있고 펫이 없으면 미완료")
    }

    // MARK: - EarnExperienceUseCase

    private func makeEarnExperienceUseCase() -> DefaultEarnExperienceUseCase {
        DefaultEarnExperienceUseCase(
            learningHistoryRepository: DefaultLearningHistoryRepository(context: context),
            petRepository: repository,
            analytics: NoopAnalyticsTracker()
        )
    }

    func test_경험치_적립은_경험치만_올리고_정산_시각을_보존한다() throws {
        let stateUpdatedAt = hoursAgo(24)
        _ = try repository.createPet(makePet(hp: 20, stateUpdatedAt: stateUpdatedAt))

        let gain = try makeEarnExperienceUseCase().commit(earned: 30, correct: 2, total: 4)

        XCTAssertEqual(gain.total, 30)
        guard let saved = try repository.readPet() else { return XCTFail("펫 저장 실패") }
        XCTAssertEqual(saved.experience, 30)
        XCTAssertEqual(saved.state.hp, 20)
        XCTAssertEqual(
            saved.state.updatedAt.timeIntervalSince1970,
            stateUpdatedAt.timeIntervalSince1970,
            accuracy: 0.001
        )
    }

    func test_펫이_없으면_획득_성공을_반환하지_않는다() throws {
        XCTAssertThrowsError(try makeEarnExperienceUseCase().commit(earned: 30, correct: 4, total: 4))
        XCTAssertNil(try repository.readPet())
    }
}
