import Foundation

/// 정답 1회 경험치. `nil`은 한 번도 푼 적 없는 단어다.
extension Optional where Wrapped == LearningStats {
    var experienceReward: Int {
        let base = 10
        let noveltyMax = 10
        let difficultyMax = 20

        guard case .some(let stats) = self, stats.total > 0 else {
            return base + noveltyMax
        }
        let novelty = max(0, noveltyMax - stats.total * 2)
        let difficulty = Int((Double(difficultyMax) * (1 - stats.accuracy)).rounded())
        return base + novelty + difficulty
    }
}
