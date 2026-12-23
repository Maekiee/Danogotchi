import CoreData
@testable import Danogotchi
import Testing

@Suite(.tags(.integration))
@MainActor
final class PetPersistenceTests {
    private let context: NSManagedObjectContext
    private let repository: DefaultPetRepository

    init() {
        context = makeInMemoryContext()
        repository = DefaultPetRepository(context: context)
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

        let saved = try #require(try repository.readPet(), "펫 저장 실패")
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
        let first = try repository.createPet(makePet(name: "첫째"))
        let second = try repository.createPet(makePet(name: "둘째"))

        #expect(second.id == first.id)
        #expect(second.name == "첫째")
        #expect(petCount() == 1)
    }

    @Test("전체 저장이 정산 결과를 그대로 덮어쓴다") func fullSaveOverwritesWithSettledResult() throws {
        let pet = try repository.createPet(makePet(satiety: 60, stateUpdatedAt: hoursAgo(10)))
        var settled = pet
        settled.state = pet.state.settled(now: testBase)

        try repository.updatePet(settled)

        let saved = try #require(try repository.readPet(), "펫 저장 실패")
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

        let saved = try #require(try repository.readPet(), "펫 저장 실패")
        #expect(saved.experience == 100)
        #expect(saved.state.satiety == 30)
        #expect(saved.state.hp == 12)
        #expect(abs(saved.state.updatedAt.timeIntervalSince1970 - stateUpdatedAt.timeIntervalSince1970) <= 0.001)
    }

    @Test("펫이 없으면 경험치 가산은 실패한다") func addingExperienceFailsWithoutPet() {
        #expect(throws: Error.self) { try repository.addExperience(10) }
    }

    // MARK: - UseCase 연결

    @Test("온보딩에서 만든 펫은 돌보기와 경험치 적립까지 같은 저장소에 이어진다") func createdPetKeepsCareAndEarnedExperience() throws {
        let analytics = NoopAnalyticsTracker()
        let create = DefaultCreatePetUseCase(
            petRepository: repository, analytics: analytics, makeID: { UUID() }, now: { hoursAgo(24) }
        )
        let pet = try create.execute(type: .sprout, name: "새싹")
        #expect(try create.execute(type: .sprout, name: "다른이름") == pet)
        #expect(petCount() == 1)

        _ = try DefaultEarnExperienceUseCase(petRepository: repository, analytics: analytics)
            .execute(earned: 30, correct: 2, total: 4)
        let cared = try DefaultCarePetUseCase(petRepository: repository, analytics: analytics, now: { testBase })
            .execute(stat: .satiety)

        let saved = try #require(try repository.readPet(), "펫 저장 실패")
        #expect(saved == cared?.info.pet)
        #expect(saved.experience == 30)
        #expect(saved.state.updatedAt == testBase)
    }
}
