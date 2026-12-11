@testable import Danogotchi
import Foundation
import Testing

final class ExperienceGainTests {
    @Test func perfectBonusRequiresNonEmptyPerfectSession() {
        #expect(ExperienceGain.perfectBonus(correct: 20, total: 20) == 100)
        #expect(ExperienceGain.perfectBonus(correct: 19, total: 20) == 0)
        #expect(ExperienceGain.perfectBonus(correct: 0, total: 0) == 0)
    }
}
