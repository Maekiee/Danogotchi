@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

final class DatabasePreparationErrorTests {
    @Test func taggingWrapsFailureWithStageAndKeepsCause() {
        let cause = CocoaError(.fileWriteOutOfSpace)

        if let error = #expect(throws: (any Error).self, performing: { try DatabasePreparationError.tagging(.seed) { throw cause } }) {
            let tagged = error as? DatabasePreparationError
            #expect(tagged?.stage == .seed)
            #expect(tagged?.underlying as? CocoaError == cause)
        }
        #expect(throws: Never.self) { try DatabasePreparationError.tagging(.seed) {} }
    }

    /// 스택 로드(loadStore) 안에서 preflight 클로저가 실패해도 preflight로 남아야 한다
    @Test func outerTaggingKeepsInnerStage() {
        if let error = #expect(throws: (any Error).self, performing: { try DatabasePreparationError.tagging(.loadStore) {
            try DatabasePreparationError.tagging(.preflight) { throw StudyStatsDataError.invalidIdentifiers }
        } }) {
            #expect((error as? DatabasePreparationError)?.stage == .preflight)
        }
    }

    @Test func stageIsFixedCodeAndCauseIsUnderlyingError() throws {
        let stages: [(DatabasePreparationError.Stage, Int)] = [(.preflight, 1), (.loadStore, 2), (.backfill, 3), (.seed, 4)]
        for (stage, code) in stages {
            let nsError = DatabasePreparationError(stage: stage, underlying: CocoaError(.fileReadUnknown)) as NSError
            #expect(nsError.domain == "danogotchi.database_preparation")
            #expect(nsError.code == code)
            let underlying = try #require(nsError.userInfo[NSUnderlyingErrorKey] as? NSError)
            #expect(underlying.domain == NSCocoaErrorDomain)
            #expect(underlying.code == CocoaError.fileReadUnknown.rawValue)
        }
    }
}
