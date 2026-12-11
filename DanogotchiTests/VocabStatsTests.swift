@testable import Danogotchi
import XCTest

final class VocabStatsTests: XCTestCase {
    private let now = statsDate()

    /// UI 테스트 예시 데이터와 같은 값
    private var examples: [VocabStats] {
        [
            stats("journey", correct: 267, total: 342, part: "noun"),
            stats("efficient", correct: 5, total: 5, part: "adj"),
            stats("prepare", correct: 1, total: 4, part: "verb"),
            stats("moment", correct: 2, total: 3, part: "noun"),
            stats("happily", correct: 1, total: 2, part: "unknown")
        ]
    }

    func test_lowAccuracyOrder() {
        XCTAssertEqual(words(examples, .lowAccuracy), ["prepare", "happily", "moment", "journey", "efficient"])
    }

    func test_highAccuracyOrder() {
        XCTAssertEqual(words(examples, .highAccuracy), ["efficient", "journey", "moment", "happily", "prepare"])
    }

    func test_partFilterKeepsOrder() {
        XCTAssertEqual(words(examples, .lowAccuracy, part: .noun), ["moment", "journey"])
    }

    func test_sameAccuracyPutsMoreAnsweredWordFirstInBothOrders() {
        let list = [stats("a", correct: 1, total: 4), stats("b", correct: 2, total: 8)]
        XCTAssertEqual(words(list, .lowAccuracy), ["b", "a"])
        XCTAssertEqual(words(list, .highAccuracy), ["b", "a"])
    }

    func test_accuracyComparesDisplayedRoundedPercent() {
        let list = [stats("a", correct: 1, total: 3), stats("b", correct: 167, total: 500)]
        XCTAssertEqual(words(list, .lowAccuracy), ["b", "a"])
    }

    func test_unclassifiedWordAppearsOnlyInAllParts() {
        let list = [stats("a", correct: 1, total: 1, part: "unknown")]
        XCTAssertEqual(words(list, .lowAccuracy), ["a"])
        XCTAssertEqual(words(list, .lowAccuracy, part: .noun), [])
    }

    func test_partWithoutWordsIsEmpty() {
        XCTAssertEqual(words(examples, .lowAccuracy, part: .adv), [])
    }

    func test_sameCountsPutRecentAnswerFirst() {
        let list = [stats("old", correct: 1, total: 2, at: now.addingTimeInterval(-60)), stats("new", correct: 1, total: 2)]
        XCTAssertEqual(words(list, .lowAccuracy), ["new", "old"])
        XCTAssertEqual(words(list, .highAccuracy), ["new", "old"])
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
