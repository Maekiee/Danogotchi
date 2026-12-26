import Foundation

public struct ExperienceGain: Equatable, Sendable {
    let earned: Int
    public let perfectBonus: Int

    public init(earned: Int, perfectBonus: Int) {
        self.earned = earned
        self.perfectBonus = perfectBonus
    }

    public var total: Int { earned + perfectBonus }
}

extension ExperienceGain {
    static func perfectBonus(correct: Int, total: Int) -> Int {
        guard total > 0, correct == total else { return 0 }
        return total * total / 4
    }
}
