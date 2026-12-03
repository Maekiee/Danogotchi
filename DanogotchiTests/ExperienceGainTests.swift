import XCTest
@testable import Danogotchi

final class ExperienceGainTests: XCTestCase {
    func test_perfectBonusRequiresNonEmptyPerfectSession() {
        XCTAssertEqual(ExperienceGain.perfectBonus(correct: 20, total: 20), 100)
        XCTAssertEqual(ExperienceGain.perfectBonus(correct: 19, total: 20), 0)
        XCTAssertEqual(ExperienceGain.perfectBonus(correct: 0, total: 0), 0)
    }
}
