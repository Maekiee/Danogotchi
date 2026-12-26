import Foundation

public struct StudyStats: Equatable, Sendable {
    public struct Category: Equatable, Sendable, Identifiable {
        public let id: String
        public let total: Int
    }

    public let totalAnswers: Int
    let totalCorrect: Int
    public let words: [VocabStats]
    public let topics: [Category]
    public let parts: [Category]

    public var accuracyPercent: Int { LearningStats(correct: totalCorrect, total: totalAnswers).accuracyPercent }
}

extension StudyStats {
    public init(records: StudyStatsRecords, now: Date) {
        let rows = records.histories.filter { $0.createAt <= now }
        let words = rows.vocabStats()
        let partGroups = Dictionary(grouping: words) {
            StudyStatsCategoryKind.partOfSpeech.identifier($0.snapshot.partOfSpeechSnapshot)
        }
        let topicGroups = Dictionary(grouping: rows) { StudyStatsCategoryKind.topic.identifier($0.topicSnapshot) }
        self.init(
            totalAnswers: rows.count, totalCorrect: rows.filter(\.isCorrect).count,
            words: words,
            topics: StudyStatsCategoryKind.topic.identifiers.map {
                Category(id: $0, total: topicGroups[$0]?.count ?? 0)
            },
            parts: StudyStatsCategoryKind.partOfSpeech.identifiers.map {
                Category(id: $0, total: partGroups[$0]?.count ?? 0)
            }
        )
    }
}
