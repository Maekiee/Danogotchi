import Foundation

public struct LearningStats: Sendable {
    let correct: Int
    let total: Int

    public init(correct: Int, total: Int) {
        self.correct = correct
        self.total = total
    }

    var accuracy: Double {
        total > 0 ? Double(correct) / Double(total) : 0
    }

    var accuracyPercent: Int { Int((accuracy * 100).rounded()) }
}

extension [LearningHistory] {
    func statsByVocab() -> [UUID: LearningStats] {
        Dictionary(grouping: self, by: { $0.vocabId })
            .mapValues { histories in
                LearningStats(
                    correct: histories.filter(\.isCorrect).count,
                    total: histories.count
                )
            }
    }
}
