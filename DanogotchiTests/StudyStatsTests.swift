@testable import Danogotchi
import Foundation
import Testing

final class StudyStatsTests {
    private let now = statsDate()

    /// 기준값 없는 measure는 느려져도 실패하지 않아 한 번만 집계
    @Test func largeSyntheticHistoryAggregatesEveryAnswerAndWord() {
        let words = makeQuizWords(500)
        let rows = (0..<30000).map { index in
            LearningHistory(id: UUID(), vocabId: words[index % words.count].id,
                            isCorrect: index % 3 != 0, createAt: now.addingTimeInterval(-Double(index)))
        }
        let stats = aggregate(rows)
        #expect(stats.totalAnswers == 30000)
        #expect(stats.words.count == 500)
    }

    @Test func uniqueWordsWeightedAccuracyAndPartDistribution() {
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
        #expect(stats.words.count == 3)
        #expect(stats.totalAnswers == 5)
        #expect(stats.totalCorrect == 3)
        #expect(stats.parts.first { $0.id == "noun" }?.total == 2)
        #expect(stats.parts.first { $0.id == "verb" }?.total == 1)
        #expect(stats.parts.reduce(0) { $0 + $1.total } == stats.words.count)
    }

    @Test func originalAndCopyShareIdentityButLatestSnapshotRepresentsWord() {
        let word = makeQuizWords(1)[0]
        let original = makeQuizAnswer(word, createAt: statsDate(2026, 9, 25)).history
        var copy = LearningHistory(id: UUID(), vocabId: UUID(), isCorrect: false, createAt: now)
        copy.sourceWordIdSnapshot = word.id
        copy.wordSnapshot = "changed"
        copy.meaningSnapshot = "수정한 뜻"
        copy.partOfSpeechSnapshot = "verb"
        let stats = aggregate([copy, original])
        #expect(stats.words.count == 1)
        #expect(stats.words.first?.snapshot.meaningSnapshot == "수정한 뜻")
        #expect(stats.words.first?.total == 2)
        #expect(stats.parts.first { $0.id == "verb" }?.total == 1)
        #expect([copy, original].statsByVocab().count == 2)
    }

    @Test func latestSnapshotDecidesPartAndUnknownsRemainIncluded() {
        let word = makeQuizWords(1)[0]
        var old = makeQuizAnswer(word, createAt: statsDate(2025, 8, 20)).history
        old.partOfSpeechSnapshot = "noun"
        var latest = makeQuizAnswer(word, createAt: now).history
        latest.partOfSpeechSnapshot = "new-part"
        latest.topicSnapshot = "myBook"
        let stats = aggregate([latest, old])
        #expect(stats.words.count == 1)
        #expect(stats.words.first?.total == 2)
        #expect(stats.totalAnswers == 2)
        #expect(stats.parts.first { $0.id == "unknown" }?.total == 1)
        #expect(stats.parts.first { $0.id == "noun" }?.total == 0)
        #expect(stats.topics.first { $0.id == "unknown" }?.total == 2)
    }

    @Test func futureAnswersAreExcluded() {
        let future = answers(UUID(), correct: 1, total: 1, at: now.addingTimeInterval(1))
        let stats = aggregate(future + answers(UUID(), correct: 0, total: 1))
        #expect(stats.totalAnswers == 1)
        #expect(stats.words.count == 1)
    }

    @Test func emptyHistoryHasNoAnswersAndWords() {
        let empty = aggregate([])
        #expect(empty.totalAnswers == 0)
        #expect(empty.words.isEmpty)
    }

    @Test func topicsCountAnswersAndPartsCountUniqueWordsOverAllPeriod() {
        let travel = answers(UUID(), correct: 2, total: 3, at: statsDate(2025, 1, 1), topic: "travel", part: "noun")
        let business = answers(UUID(), correct: 0, total: 1, topic: "business", part: "verb")
        let stats = aggregate(travel + business)
        #expect(stats.topics.map(\.id) == ["travel", "business", "emotion", "life", "unknown"])
        #expect(stats.topics.map(\.total) == [3, 1, 0, 0, 0])
        #expect(stats.parts.map(\.id) == ["noun", "verb", "adj", "adv", "unknown"])
        #expect(stats.parts.map(\.total) == [1, 1, 0, 0, 0])
    }

    @Test func stableRankingByIdForLegacyRows() throws {
        let ids = try [#require(UUID(uuidString: "00000000-0000-0000-0000-000000000001")),
                       #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002"))]
        let rows = ids.reversed().map { LearningHistory(id: UUID(), vocabId: $0, isCorrect: true, createAt: now) }
        #expect(aggregate(rows).words.map(\.id) == ids)
    }

    private func aggregate(_ rows: [LearningHistory]) -> StudyStats {
        StudyStats(records: .init(histories: rows, sessions: []), now: now)
    }

    /// 한 단어의 풀이 total회 중 앞 correct회 정답
    private func answers(_ id: UUID, correct: Int, total: Int, at date: Date? = nil,
                         topic: String? = nil, part: String? = nil) -> [LearningHistory] {
        (0..<total).map {
            LearningHistory(id: UUID(), vocabId: id, isCorrect: $0 < correct, createAt: date ?? now,
                            topicSnapshot: topic, partOfSpeechSnapshot: part)
        }
    }
}
