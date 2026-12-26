import CoreData
import OSLog
import Util

@MainActor
public final class CoreDataStack {
    private let container: NSPersistentContainer
    private var isPrepared = false
    private let willLoadStore: (URL) throws -> Void
    private let didLoadStore: (NSManagedObjectContext) throws -> Void

    public var viewContext: NSManagedObjectContext { container.viewContext }

    public init(
        name: String,
        model: NSManagedObjectModel,
        willLoadStore: @escaping (URL) throws -> Void,
        didLoadStore: @escaping (NSManagedObjectContext) throws -> Void
    ) {
        container = NSPersistentContainer(name: name, managedObjectModel: model)
        self.willLoadStore = willLoadStore
        self.didLoadStore = didLoadStore
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
    }

    public func prepareStore() throws {
        guard !isPrepared else { return }
        if container.persistentStoreCoordinator.persistentStores.isEmpty {
            for description in container.persistentStoreDescriptions {
                if let url = description.url, description.type == NSSQLiteStoreType {
                    try willLoadStore(url)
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
    public func saveOrRollback() throws {
        guard hasChanges else { return }
        do {
            try save()
        } catch {
            rollback()
            AppLogger.database.failure("CoreData 저장 실패", error)
            throw error
        }
    }
}
