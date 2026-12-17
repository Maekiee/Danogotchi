import CoreData
import OSLog

@MainActor
final class CoreDataStack {
    private let container: NSPersistentContainer
    private var isPrepared = false
    private let willLoadStore: (URL, NSManagedObjectModel) throws -> Void
    private let didLoadStore: (NSManagedObjectContext) throws -> Void

    var viewContext: NSManagedObjectContext { container.viewContext }

    init(
        modelName: String,
        willLoadStore: @escaping (URL, NSManagedObjectModel) throws -> Void,
        didLoadStore: @escaping (NSManagedObjectContext) throws -> Void
    ) {
        container = NSPersistentContainer(name: modelName)
        self.willLoadStore = willLoadStore
        self.didLoadStore = didLoadStore
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        container.newBackgroundContext()
    }

    func prepareStore() throws {
        guard !isPrepared else { return }
        if container.persistentStoreCoordinator.persistentStores.isEmpty {
            for description in container.persistentStoreDescriptions {
                if let url = description.url, description.type == NSSQLiteStoreType {
                    try willLoadStore(url, container.managedObjectModel)
                }
                description.shouldAddStoreAsynchronously = false
                description.shouldMigrateStoreAutomatically = true
                description.shouldInferMappingModelAutomatically = true
            }
            var loadError: Error?
            container.loadPersistentStores { _, error in loadError = error }
            if let loadError { throw loadError }
        }
        try didLoadStore(viewContext)
        isPrepared = true
    }
}

extension NSManagedObjectContext {
    /// 저장 실패 시 변경 내용 롤백
    func saveOrRollback() throws {
        guard hasChanges else { return }
        do {
            try save()
        } catch {
            rollback()
            AppLogger.database.error("CoreData 저장 실패: \(String(describing: error), privacy: .public)")
            CrashReporter.record(error)
            throw error
        }
    }
}
