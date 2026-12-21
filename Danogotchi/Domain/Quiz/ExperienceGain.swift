import Foundation

struct ExperienceGain: Equatable {
    let earned: Int
    let perfectBonus: Int
    var total: Int { earned + perfectBonus }
}

extension ExperienceGain {
    static func perfectBonus(correct: Int, total: Int) -> Int {
        guard total > 0, correct == total else { return 0 }
        return total * total / 4
    }
}
