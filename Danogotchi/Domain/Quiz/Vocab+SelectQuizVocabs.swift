import Foundation

extension Array where Element == Vocab {
    /// 토너먼트 선택: 랜덤 후보 2개 중 학습횟수(total)가 낮은 단어를 채택한다. 동률이면 랜덤.
    /// 채택된 단어는 후보에서 제외되고, 탈락한 단어는 후보에 남는다.
    /// 단어 수가 `limit` 이하면 고를 필요가 없어 전부 섞어 돌려준다.
    func selectQuizVocabs<G: RandomNumberGenerator>(
        stats: [UUID: LearningStats],
        limit: Int,
        using generator: inout G
    ) -> [Vocab] {
        // 아래 반복은 마지막 후보 1개를 고르지 못해 limit 이하에서 단어가 빠진다
        guard count > limit else { return shuffled(using: &generator) }

        var candidates = self
        var selected: [Vocab] = []
        selected.reserveCapacity(limit)

        while selected.count < limit, candidates.count >= 2 {
            // 서로 다른 두 후보 인덱스를 뽑는다
            let firstIndex = Int.random(in: 0..<candidates.count, using: &generator)
            var secondIndex = Int.random(in: 0..<(candidates.count - 1), using: &generator)
            if secondIndex >= firstIndex { secondIndex += 1 }

            // 이력 없는 신규 단어는 학습횟수 0으로 취급되어 항상 우선 채택된다
            let firstTotal = stats[candidates[firstIndex].id]?.total ?? 0
            let secondTotal = stats[candidates[secondIndex].id]?.total ?? 0

            let winnerIndex: Int
            if firstTotal != secondTotal {
                winnerIndex = firstTotal < secondTotal ? firstIndex : secondIndex
            } else {
                winnerIndex = Bool.random(using: &generator) ? firstIndex : secondIndex
            }
            selected.append(candidates.remove(at: winnerIndex))
        }

        // 학습횟수가 낮은 단어가 앞쪽에 몰리는 채택 순서 편향을 제거한다
        return selected.shuffled(using: &generator)
    }
}
