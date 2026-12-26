import Foundation

/// 원본 단어 기준 풀이 통계
public struct VocabStats: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let snapshot: LearningHistory
    public let total: Int
    public let correct: Int

    public init(id: UUID, snapshot: LearningHistory, total: Int, correct: Int) {
        self.id = id
        self.snapshot = snapshot
        self.total = total
        self.correct = correct
    }

    var accuracy: Double { Double(correct) / Double(total) }
    public var accuracyPercent: Int { LearningStats(correct: correct, total: total).accuracyPercent }
}

extension [LearningHistory] {
    /// 원본 단어별로 묶어 정답 횟수순 정렬
    func vocabStats() -> [VocabStats] {
        let grouped = Dictionary(grouping: self, by: \.statsWordId)
        let words = grouped.compactMap { id, answers -> VocabStats? in
            guard let latest = answers.max(by: {
                $0.createAt == $1.createAt ? $0.id.uuidString < $1.id.uuidString : $0.createAt < $1.createAt
            }) else { return nil }
            return VocabStats(id: id, snapshot: latest, total: answers.count,
                              correct: answers.filter(\.isCorrect).count)
        }
        return words.sorted {
            if $0.correct != $1.correct { return $0.correct > $1.correct }
            if $0.accuracy != $1.accuracy { return $0.accuracy > $1.accuracy }
            if $0.snapshot.createAt != $1.snapshot.createAt { return $0.snapshot.createAt > $1.snapshot.createAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}

extension VocabStats {
    public enum Order: Sendable { case highAccuracy, lowAccuracy }
}

extension [VocabStats] {
    /// 정렬·품사 필터, part가 nil이면 전체 품사
    public func sorted(by order: VocabStats.Order, part: PartOfSpeech?) -> [VocabStats] {
        let isLow = order == .lowAccuracy
        return filter { part == nil || $0.snapshot.partOfSpeechSnapshot == part?.rawValue }.sorted {
            if $0.accuracyPercent != $1.accuracyPercent { return ($0.accuracyPercent < $1.accuracyPercent) == isLow }
            let lhs = isLow ? $0.total - $0.correct : $0.correct
            let rhs = isLow ? $1.total - $1.correct : $1.correct
            if lhs != rhs { return lhs > rhs }
            if $0.snapshot.createAt != $1.snapshot.createAt { return $0.snapshot.createAt > $1.snapshot.createAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}
