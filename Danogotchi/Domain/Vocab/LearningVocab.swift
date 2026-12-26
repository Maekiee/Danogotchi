import Foundation

/// 단어와 학습 기록·저장 여부
public struct LearningVocab: Hashable, Sendable {
    public let word: Vocab
    public let learningCount: Int
    let accuracy: Double
    public var isSaved: Bool = false

    public init(word: Vocab, learningCount: Int, accuracy: Double, isSaved: Bool = false) {
        self.word = word
        self.learningCount = learningCount
        self.accuracy = accuracy
        self.isSaved = isSaved
    }

    public var accuracyPercent: Int { Int(accuracy * 100) }
}

extension LearningVocab {
    init(word: Vocab, stats: LearningStats?, isSaved: Bool = false) {
        self.init(
            word: word,
            learningCount: stats?.total ?? 0,
            accuracy: stats?.accuracy ?? 0,
            isSaved: isSaved
        )
    }
}

extension [Vocab] {
    /// 단어에 학습 기록과 나의 단어장 저장 여부 결합
    func joined(stats: [UUID: LearningStats], savedSourceIDs: Set<UUID>) -> [LearningVocab] {
        map { LearningVocab(word: $0, stats: stats[$0.id], isSaved: $0.isSaveable && savedSourceIDs.contains($0.id)) }
    }
}
