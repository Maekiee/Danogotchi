@testable import Danogotchi
import Foundation
import Testing

final class SelectQuizVocabsTests {
    @Test func choosesLessStudiedOfTwoCandidates() {
        let words = makeQuizWords(2)
        let stats = [words[0].id: LearningStats(correct: 8, total: 10)]
        var generator = SystemRandomNumberGenerator()
        let result = words.selectQuizVocabs(stats: stats, limit: 1, using: &generator)
        #expect(result.map(\.id) == [words[1].id])
    }

    /// 마지막 자리를 고를 때도 후보가 2개 남아 limit을 정확히 채운다 (21개가 경계)
    @Test func returnsLimitDistinctWordsWhenAboveLimit() {
        var generator = SystemRandomNumberGenerator()
        for count in [21, 30] {
            let words = makeQuizWords(count)
            let ids = words.selectQuizVocabs(stats: [:], limit: 20, using: &generator).map(\.id)
            #expect(ids.count == 20, "count \(count)")
            #expect(Set(ids).count == 20, "count \(count)")
            #expect(Set(ids).isSubset(of: Set(words.map(\.id))), "count \(count)")
        }
    }

    @Test func returnsEveryWordWhenNotMoreThanLimit() {
        let words = makeQuizWords(5)
        var generator = SystemRandomNumberGenerator()
        for limit in [5, 20] {
            let result = words.selectQuizVocabs(stats: [:], limit: limit, using: &generator)
            #expect(Set(result.map(\.id)) == Set(words.map(\.id)), "limit \(limit)")
            #expect(result.count == words.count, "limit \(limit)")
        }
    }
}
