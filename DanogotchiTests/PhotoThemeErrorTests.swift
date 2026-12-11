@testable import Danogotchi
import Foundation
import Testing

final class PhotoThemeErrorTests {
    @Test func everyCaseHasFixedDomainAndCode() {
        let cases: [(PhotoThemeError, Int)] = [
            (.transferFailed, 1), (.unsupportedFormat, 2), (.encodingFailed, 3), (.invalidCrop, 4)
        ]
        for (error, code) in cases {
            let nsError = error as NSError
            #expect(nsError.domain == "danogotchi.photo_theme")
            #expect(nsError.code == code, "\(error)")
        }
    }
}
