import Foundation

extension [Vocab] {
    /// 랜덤 후보 2개 중 학습 횟수가 적은 단어를 뽑는 토너먼트 선택
    func selectQuizVocabs(
        stats: [UUID: LearningStats],
        limit: Int,
        using generator: inout some RandomNumberGenerator
    ) -> [Vocab] {
        guard count > limit else { return shuffled(using: &generator) }

        var candidates = self
        var selected: [Vocab] = []
        selected.reserveCapacity(limit)

        while selected.count < limit, candidates.count >= 2 {
            let firstIndex = Int.random(in: 0..<candidates.count, using: &generator)
            var secondIndex = Int.random(in: 0..<(candidates.count - 1), using: &generator)
            if secondIndex >= firstIndex { secondIndex += 1 }

            let firstTotal = stats[candidates[firstIndex].id]?.total ?? 0
            let secondTotal = stats[candidates[secondIndex].id]?.total ?? 0

            let winnerIndex: Int = if firstTotal != secondTotal {
                firstTotal < secondTotal ? firstIndex : secondIndex
            } else {
                Bool.random(using: &generator) ? firstIndex : secondIndex
            }
            selected.append(candidates.remove(at: winnerIndex))
        }

        return selected.shuffled(using: &generator)
    }
}
