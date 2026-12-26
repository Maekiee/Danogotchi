@testable import Core
import CoreData
@testable import Data
@testable import Domain
import Testing

/// 스토어를 열기 직전에 실패시켜 실제 스토어 파일은 건드리지 않는다
@Suite(.tags(.integration))
@MainActor
final class DefaultDatabasePreparerTests {
    @Test func storeLoadFailureIsTaggedAsLoadStore() throws {
        let tagged = try preparationError(failingWith: CocoaError(.fileReadCorruptFile))

        #expect(tagged.stage == .loadStore)
        #expect((tagged.underlying as? CocoaError)?.code == .fileReadCorruptFile)
    }

    @Test func stageTaggedBeforeLoadIsKept() throws {
        let preflight = DatabasePreparationError(stage: .preflight, underlying: CocoaError(.fileReadUnknown))

        #expect(try preparationError(failingWith: preflight).stage == .preflight)
    }

    /// 준비 실패는 저장 실패로 감싸고, 담긴 원래 에러에 단계가 남는다
    private func preparationError(failingWith error: Error) throws -> DatabasePreparationError {
        let stack = CoreDataStack(name: "Model", model: testModel, willLoadStore: { _ in throw error }, didLoadStore: { _ in })
        let failure = try #require(throws: DomainError.self) {
            try DefaultDatabasePreparer(stack: stack).prepareIfNeeded()
        }
        guard case .storage = failure else { throw failure }
        return try #require(failure.underlying as? DatabasePreparationError)
    }
}
