@testable import Danogotchi
import Foundation
import Testing

final class LocationErrorTests {
    @Test func everyCaseHasFixedDomainAndCode() {
        let cases: [(LocationError, Int)] = [(.permissionDenied, 1), (.requestInProgress, 2)]
        for (error, code) in cases {
            let nsError = error as NSError
            #expect(nsError.domain == "danogotchi.location")
            #expect(nsError.code == code, "\(error)")
        }
    }
}
