#if DEBUG
    import Foundation

    extension VocabStats {
        static var mock: VocabStats {
            let snapshot = LearningHistory(
                id: UUID(), vocabId: UUID(), isCorrect: true, createAt: Date(timeIntervalSince1970: 1_700_000_000),
                wordSnapshot: "journey", meaningSnapshot: "여행", topicSnapshot: "travel", partOfSpeechSnapshot: "noun"
            )
            return VocabStats(id: snapshot.vocabId, snapshot: snapshot, total: 342, correct: 267)
        }
    }
#endif
