import Domain
import Foundation

final class DefaultDatabasePreparer: DatabasePreparing {
    private let stack: CoreDataStack

    init(stack: CoreDataStack) {
        self.stack = stack
    }

    /// DB 준비, 단계 없는 실패는 스토어 로드 실패로 처리
    func prepareIfNeeded() throws {
        try DomainError.wrappingStorage {
            try DatabasePreparationError.tagging(.loadStore) { try stack.prepareStore() }
            try DatabasePreparationError.tagging(.seed) { try DatabaseSeeder.seedIfNeeded(context: stack.viewContext) }
        }
    }
}
