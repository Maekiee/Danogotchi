import XCTest
@testable import Danogotchi

final class StudyStatsTests: XCTestCase {
    private let calendar = statsCalendar()
    private let now = statsDate()

    // 기준값 없는 measure는 느려져도 실패하지 않아 한 번만 집계
    func test_largeSyntheticHistoryAggregatesEveryAnswerAndWord() {
        let words = makeQuizWords(500)
        let rows = (0..<30_000).map { index in
            LearningHistory(id: UUID(), vocabId: words[index % words.count].id,
                            isCorrect: index % 3 != 0, createAt: now.addingTimeInterval(-Double(index)))
        }
        let stats = aggregate(rows)
        XCTAssertEqual(stats.totalAnswers, 30_000)
        XCTAssertEqual(stats.words.count, 500)
    }

    func test_uniqueWordsWeightedAccuracyAndPartDistribution() {
        let words = makeQuizWords(3)
        var rows = [
            makeQuizAnswer(words[0], createAt: now).history,
            makeQuizAnswer(words[0], createAt: now).history,
            makeQuizAnswer(words[0], isCorrect: false, createAt: now).history,
            makeQuizAnswer(words[1], createAt: now).history,
            makeQuizAnswer(words[2], isCorrect: false, createAt: now).history
        ]
        rows[4].partOfSpeechSnapshot = "verb"
        let stats = aggregate(rows)
        XCTAssertEqual(stats.words.count, 3)
        XCTAssertEqual(stats.totalAnswers, 5)
        XCTAssertEqual(stats.totalCorrect, 3)
        XCTAssertEqual(stats.parts.first { $0.id == "noun" }?.total, 2)
        XCTAssertEqual(stats.parts.first { $0.id == "verb" }?.total, 1)
        XCTAssertEqual(stats.parts.reduce(0) { $0 + $1.total }, stats.words.count)
    }

    func test_originalAndCopyShareIdentityButLatestSnapshotRepresentsWord() {
        let word = makeQuizWords(1)[0]
        let original = makeQuizAnswer(word, createAt: statsDate(2026, 9, 25)).history
        var copy = LearningHistory(id: UUID(), vocabId: UUID(), isCorrect: false, createAt: now)
        copy.sourceWordIdSnapshot = word.id
        copy.wordSnapshot = "changed"
        copy.meaningSnapshot = "수정한 뜻"
        copy.partOfSpeechSnapshot = "verb"
        let stats = aggregate([copy, original])
        XCTAssertEqual(stats.words.count, 1)
        XCTAssertEqual(stats.words.first?.snapshot.meaningSnapshot, "수정한 뜻")
        XCTAssertEqual(stats.words.first?.total, 2)
        XCTAssertEqual(stats.parts.first { $0.id == "verb" }?.total, 1)
        XCTAssertEqual(stats.start, calendar.startOfDay(for: original.createAt))
        XCTAssertEqual([copy, original].statsByVocab().count, 2)
    }

    func test_latestSnapshotDecidesPartAndUnknownsRemainIncluded() {
        let word = makeQuizWords(1)[0]
        var old = makeQuizAnswer(word, createAt: statsDate(2025, 8, 20)).history
        old.partOfSpeechSnapshot = "noun"
        var latest = makeQuizAnswer(word, createAt: now).history
        latest.partOfSpeechSnapshot = "new-part"
        latest.topicSnapshot = "myBook"
        let stats = aggregate([latest, old])
        XCTAssertEqual(stats.words.count, 1)
        XCTAssertEqual(stats.words.first?.total, 2)
        XCTAssertEqual(stats.totalAnswers, 2)
        XCTAssertEqual(stats.parts.first { $0.id == "unknown" }?.total, 1)
        XCTAssertEqual(stats.parts.first { $0.id == "noun" }?.total, 0)
        XCTAssertEqual(stats.topics.first { $0.id == "unknown" }?.total, 2)
    }

    func test_futureAnswersAreExcluded() {
        let future = answers(UUID(), correct: 1, total: 1, at: now.addingTimeInterval(1))
        let stats = aggregate(future + answers(UUID(), correct: 0, total: 1))
        XCTAssertEqual(stats.totalAnswers, 1)
        XCTAssertEqual(stats.words.count, 1)
    }

    func test_emptyHistoryHasNoAccuracyAndStartsToday() {
        let empty = aggregate([])
        XCTAssertEqual(empty.totalAnswers, 0)
        XCTAssertTrue(empty.words.isEmpty)
        XCTAssertEqual(empty.start, calendar.startOfDay(for: now))
    }

    func test_topicsCountAnswersAndPartsCountUniqueWordsOverAllPeriod() {
        let travel = answers(UUID(), correct: 2, total: 3, at: statsDate(2025, 1, 1), topic: "travel", part: "noun")
        let business = answers(UUID(), correct: 0, total: 1, topic: "business", part: "verb")
        let stats = aggregate(travel + business)
        XCTAssertEqual(stats.topics.map(\.id), ["travel", "business", "emotion", "life", "unknown"])
        XCTAssertEqual(stats.topics.map(\.total), [3, 1, 0, 0, 0])
        XCTAssertEqual(stats.parts.map(\.id), ["noun", "verb", "adj", "adv", "unknown"])
        XCTAssertEqual(stats.parts.map(\.total), [1, 1, 0, 0, 0])
        XCTAssertEqual(stats.start, calendar.startOfDay(for: statsDate(2025, 1, 1)))
    }

    func test_stableRankingByIdForLegacyRows() throws {
        let ids = try [XCTUnwrap(UUID(uuidString: "00000000-0000-0000-0000-000000000001")),
                       XCTUnwrap(UUID(uuidString: "00000000-0000-0000-0000-000000000002"))]
        let rows = ids.reversed().map { LearningHistory(id: UUID(), vocabId: $0, isCorrect: true, createAt: now) }
        XCTAssertEqual(aggregate(rows).words.map(\.id), ids)
    }

    private func aggregate(_ rows: [LearningHistory]) -> StudyStats {
        StudyStats(records: .init(histories: rows, sessions: []), now: now, calendar: calendar)
    }

    // 한 단어의 풀이 total회 중 앞 correct회 정답
    private func answers(_ id: UUID, correct: Int, total: Int, at date: Date? = nil,
                         topic: String? = nil, part: String? = nil) -> [LearningHistory] {
        (0..<total).map {
            LearningHistory(id: UUID(), vocabId: id, isCorrect: $0 < correct, createAt: date ?? now,
                            topicSnapshot: topic, partOfSpeechSnapshot: part)
        }
    }
}
