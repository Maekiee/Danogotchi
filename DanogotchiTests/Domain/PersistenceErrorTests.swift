@testable import Danogotchi
import Foundation
import Testing

final class PersistenceErrorTests {
    @Test func everyCaseHasFixedDomainAndCode() {
        let nsError = PersistenceError.entityNotFound as NSError
        #expect(nsError.domain == "danogotchi.persistence")
        #expect(nsError.code == 1)
    }
}
