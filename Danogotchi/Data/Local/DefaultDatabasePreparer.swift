import Core
import Domain
import Foundation

public final class DefaultDatabasePreparer: DatabasePreparing {
    private let stack: CoreDataStack

    public init(stack: CoreDataStack) {
        self.stack = stack
    }

    /// DB 준비, 단계 없는 실패는 스토어 로드 실패로 처리
    public func prepareIfNeeded() throws {
        try DomainError.wrappingStorage {
            try DatabasePreparationError.tagging(.loadStore) { try stack.prepareStore() }
            try DatabasePreparationError.tagging(.seed) { try DatabaseSeeder.seedIfNeeded(context: stack.viewContext) }
        }
    }
}
