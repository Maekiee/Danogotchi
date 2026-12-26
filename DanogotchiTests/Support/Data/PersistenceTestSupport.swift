import CoreData
@testable import Danogotchi
import Foundation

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
