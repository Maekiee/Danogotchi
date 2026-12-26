@testable import Danogotchi
import Foundation
import Testing

final class StudyStatsDataErrorTests {
    @Test func everyCaseHasFixedDomainAndCode() {
        let cases: [(StudyStatsDataError, Int)] = [
            (.invalidRecord, 1), (.conflictingAnswer, 2), (.conflictingSession, 3), (.invalidIdentifiers, 4)
        ]
        for (error, code) in cases {
            let nsError = error as NSError
            #expect(nsError.domain == "danogotchi.study_stats_data")
            #expect(nsError.code == code, "\(error)")
        }
    }
}
