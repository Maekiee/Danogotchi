@testable import Danogotchi
import Foundation
import Testing

final class VocabStatsTests {
    private let now = statsDate()

    private var examples: [VocabStats] {
        [
            stats("journey", correct: 267, total: 342, part: "noun"),
            stats("efficient", correct: 5, total: 5, part: "adj"),
            stats("prepare", correct: 1, total: 4, part: "verb"),
            stats("moment", correct: 2, total: 3, part: "noun"),
            stats("happily", correct: 1, total: 2, part: "unknown")
        ]
    }

    @Test func lowAccuracyOrder() {
        #expect(words(examples, .lowAccuracy) == ["prepare", "happily", "moment", "journey", "efficient"])
    }

    @Test func highAccuracyOrder() {
        #expect(words(examples, .highAccuracy) == ["efficient", "journey", "moment", "happily", "prepare"])
    }

    @Test func partFilterKeepsOrder() {
        #expect(words(examples, .lowAccuracy, part: .noun) == ["moment", "journey"])
    }

    @Test func sameAccuracyPutsMoreAnsweredWordFirstInBothOrders() {
        let list = [stats("a", correct: 1, total: 4), stats("b", correct: 2, total: 8)]
        #expect(words(list, .lowAccuracy) == ["b", "a"])
        #expect(words(list, .highAccuracy) == ["b", "a"])
    }

    @Test func accuracyPercentRoundsAndIsZeroWithoutAnswers() {
        #expect(LearningStats(correct: 0, total: 0).accuracyPercent == 0)
        #expect(LearningStats(correct: 1, total: 3).accuracyPercent == 33)
        #expect(LearningStats(correct: 2, total: 3).accuracyPercent == 67)
        #expect(LearningStats(correct: 3, total: 3).accuracyPercent == 100)
    }

    @Test func accuracyComparesDisplayedRoundedPercent() {
        let list = [stats("a", correct: 1, total: 3), stats("b", correct: 167, total: 500)]
        #expect(words(list, .lowAccuracy) == ["b", "a"])
    }

    @Test func unclassifiedWordAppearsOnlyInAllParts() {
        let list = [stats("a", correct: 1, total: 1, part: "unknown")]
        #expect(words(list, .lowAccuracy) == ["a"])
        #expect(words(list, .lowAccuracy, part: .noun).isEmpty)
    }

    @Test func partWithoutWordsIsEmpty() {
        #expect(words(examples, .lowAccuracy, part: .adv).isEmpty)
    }

    @Test func sameCountsPutRecentAnswerFirst() {
        let list = [stats("old", correct: 1, total: 2, at: now.addingTimeInterval(-60)), stats("new", correct: 1, total: 2)]
        #expect(words(list, .lowAccuracy) == ["new", "old"])
        #expect(words(list, .highAccuracy) == ["new", "old"])
    }

    private func words(_ list: [VocabStats], _ order: VocabStats.Order, part: PartOfSpeech? = nil) -> [String] {
        list.sorted(by: order, part: part).map(\.snapshot.wordSnapshot)
    }

    private func stats(_ word: String, correct: Int, total: Int, part: String? = nil, at date: Date? = nil) -> VocabStats {
        let id = UUID()
        let snapshot = LearningHistory(id: UUID(), vocabId: id, isCorrect: true, createAt: date ?? now,
                                       wordSnapshot: word, partOfSpeechSnapshot: part)
        return VocabStats(id: id, snapshot: snapshot, total: total, correct: correct)
    }
}
