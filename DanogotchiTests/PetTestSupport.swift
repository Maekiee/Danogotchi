import CoreData
@testable import Danogotchi
import Foundation

/// 정산 메서드가 `now`를 인자로 받으므로 고정 시각만 있으면 된다 — Clock 추상화는 만들지 않는다.
let testBase = Date(timeIntervalSince1970: 1_700_000_000)

func hoursLater(_ hours: Double) -> Date {
    testBase.addingTimeInterval(hours * 3600)
}

/// 유스케이스에 `now: { testBase }`를 넘기고 그 이전 시각으로 경과를 심는다.
func hoursAgo(_ hours: Double) -> Date {
    testBase.addingTimeInterval(-hours * 3600)
}

/// 컨테이너마다 모델을 다시 로드하면 같은 엔티티를 여러 NSEntityDescription이 주장한다는 경고가 난다.
@MainActor let testModel = NSPersistentContainer(name: "Model").managedObjectModel

/// 테스트마다 빈 스토어를 만든다. `CoreDataStack` 싱글턴은 건드리지 않는다.
@MainActor
func makeInMemoryContext() -> NSManagedObjectContext {
    let container = NSPersistentContainer(name: "Model", managedObjectModel: testModel)
    let description = NSPersistentStoreDescription()
    description.type = NSInMemoryStoreType
    container.persistentStoreDescriptions = [description]
    container.loadPersistentStores { _, error in
        precondition(error == nil, "인메모리 스토어 로드 실패: \(String(describing: error))")
    }
    return container.viewContext
}

func makeState(
    satiety: Double = 100,
    hydration: Double = 100,
    fun: Double = 100,
    cleanliness: Double = 100,
    hp: Double = PetState.maxHP,
    updatedAt: Date = testBase
) -> PetState {
    PetState(
        satiety: satiety,
        hydration: hydration,
        fun: fun,
        cleanliness: cleanliness,
        hp: hp,
        updatedAt: updatedAt
    )
}

func makePet(
    name: String = "테스트",
    level: Int = 0,
    experience: Int = 0,
    satiety: Double = 100,
    hydration: Double = 100,
    fun: Double = 100,
    cleanliness: Double = 100,
    hp: Double = PetState.maxHP,
    stateUpdatedAt: Date = testBase
) -> Pet {
    Pet(
        id: UUID(),
        type: .sprout,
        name: name,
        level: level,
        experience: experience,
        state: makeState(
            satiety: satiety,
            hydration: hydration,
            fun: fun,
            cleanliness: cleanliness,
            hp: hp,
            updatedAt: stateUpdatedAt
        ),
        createAt: testBase
    )
}

/// 결과 종류와 무관하게 정산된 상태를 꺼낸다 — 어느 결과든 저장 대상이다.
func stateAfterCare(_ state: PetState, _ stat: PetCareStat, _ now: Date) -> PetState {
    switch state.cared(stat, now: now) {
    case let .success(updated), let .alreadyFull(updated), let .dead(updated):
        updated
    }
}

// swiftlint:disable:next concurrency_escape_hatch - NSManagedObjectContext 상속에 필요, 메인에서만 씀
final class FailingSaveContext: NSManagedObjectContext, @unchecked Sendable {
    var failsSave = false

    override func save() throws {
        if failsSave { throw CocoaError(.fileWriteOutOfSpace) }
        try super.save()
    }
}

@MainActor
func makeFailingSaveContext() -> FailingSaveContext {
    let context = FailingSaveContext(concurrencyType: .mainQueueConcurrencyType)
    context.persistentStoreCoordinator = makeInMemoryContext().persistentStoreCoordinator
    return context
}
