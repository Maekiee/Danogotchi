import Foundation

/// 단어와 학습 기록·저장 여부
struct LearningVocab: Hashable {
    let word: Vocab
    let learningCount: Int
    let accuracy: Double
    var isSaved: Bool = false

    var accuracyPercent: Int { Int(accuracy * 100) }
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
