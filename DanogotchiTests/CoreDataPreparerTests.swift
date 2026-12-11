import CoreData
@testable import Danogotchi
import XCTest

/// 스토어를 열기 직전에 실패시켜 실제 스토어 파일은 건드리지 않는다
final class CoreDataPreparerTests: XCTestCase {
    func test_storeLoadFailureIsTaggedAsLoadStore() {
        let preparer = CoreDataPreparer(stack: makeStack(failingWith: CocoaError(.fileReadCorruptFile)))

        XCTAssertThrowsError(try preparer.prepareIfNeeded()) { error in
            let tagged = error as? DatabasePreparationError
            XCTAssertEqual(tagged?.stage, .loadStore)
            XCTAssertEqual((tagged?.underlying as? CocoaError)?.code, .fileReadCorruptFile)
        }
    }

    func test_stageTaggedBeforeLoadIsKept() {
        // 조립부가 preflight 단계를 붙여 던진 에러는 loadStore로 덮이지 않는다
        let preflight = DatabasePreparationError(stage: .preflight, underlying: CocoaError(.fileReadUnknown))
        let preparer = CoreDataPreparer(stack: makeStack(failingWith: preflight))

        XCTAssertThrowsError(try preparer.prepareIfNeeded()) { error in
            XCTAssertEqual((error as? DatabasePreparationError)?.stage, .preflight)
        }
    }

    private func makeStack(failingWith error: Error) -> CoreDataStack {
        CoreDataStack(modelName: "Model", willLoadStore: { _, _ in throw error }, didLoadStore: { _ in })
    }
}
