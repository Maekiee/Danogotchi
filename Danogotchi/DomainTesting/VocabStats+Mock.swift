#if DEBUG
    import Domain
    import Foundation

    extension VocabStats {
        public static func mock(
            word: String = "journey", correct: Int = 267, total: Int = 342, part: String? = "noun",
            createAt: Date = Date(timeIntervalSince1970: 1_700_000_000)
        ) -> VocabStats {
            let snapshot = LearningHistory(
                id: UUID(), vocabId: UUID(), isCorrect: true, createAt: createAt,
                wordSnapshot: word, meaningSnapshot: "여행", topicSnapshot: "travel", partOfSpeechSnapshot: part
            )
            return VocabStats(id: snapshot.vocabId, snapshot: snapshot, total: total, correct: correct)
        }
    }
#endif
