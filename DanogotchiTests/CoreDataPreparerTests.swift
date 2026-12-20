import CoreData
@testable import Danogotchi
import Testing

/// 스토어를 열기 직전에 실패시켜 실제 스토어 파일은 건드리지 않는다
@Suite(.tags(.integration))
@MainActor
final class CoreDataPreparerTests {
    @Test func storeLoadFailureIsTaggedAsLoadStore() {
        let preparer = CoreDataPreparer(stack: makeStack(failingWith: CocoaError(.fileReadCorruptFile)))

        if let error = #expect(throws: (any Error).self, performing: { try preparer.prepareIfNeeded() }) {
            let tagged = error as? DatabasePreparationError
            #expect(tagged?.stage == .loadStore)
            #expect((tagged?.underlying as? CocoaError)?.code == .fileReadCorruptFile)
        }
    }

    @Test func stageTaggedBeforeLoadIsKept() {
        let preflight = DatabasePreparationError(stage: .preflight, underlying: CocoaError(.fileReadUnknown))
        let preparer = CoreDataPreparer(stack: makeStack(failingWith: preflight))

        if let error = #expect(throws: (any Error).self, performing: { try preparer.prepareIfNeeded() }) {
            #expect((error as? DatabasePreparationError)?.stage == .preflight)
        }
    }

    private func makeStack(failingWith error: Error) -> CoreDataStack {
        CoreDataStack(modelName: "Model", willLoadStore: { _, _ in throw error }, didLoadStore: { _ in })
    }
}
